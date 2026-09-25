# frozen_string_literal: true

require_relative '../spec_helper'

describe 'sample 14 workflows' do
  def json = JSON.parse(last_response.body)

  def login(email='owner@test.test')
    post('/sessions', { email: email, password: password }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    json
  end

  def book(values=attrs)
    post('/bookings', values.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['booking']
  end

  def create_resource
    key = db[:resources].insert(name: 'Test studio', description: 'A quiet space for making.', kind: 'meeting', capacity: 6, amenities: 'Wi-Fi', image_url: 'meeting',
                                active: true, version: 1,

                                created_at: Time.now.utc, updated_at: Time.now.utc)
    (0..6).each { |d| db[:opening_hours].insert(resource_id: key, weekday: d, opens: 480, closes: 1200) }
    key
  end

  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp14::ROOT, 'config.ru')) }
  let(:db) { DB }
  let(:auth) { Auth }
  let(:password) { 'example123456' }

  before do
    [:bookings, :blocks, :opening_hours, :resources, :uploads, :sessions, :users].each { |table| db[table].delete }
    auth.instance_variable_set(:@attempts, {})
    encoded = auth.hash_password(password)
    %w[owner other admin].each do |name|
      db[:users].insert(name: name, email: "#{name}@test.test", password_hash: encoded, role: name == 'admin' ? 'admin' : 'member', created_at: Time.now.utc)
    end
    header 'CONTENT_TYPE', 'application/json'
    login
  end

  it 'protects accounts and revokes sessions' do
    expect(json['user']).not_to have_key('password_hash')
    post('/accounts', { name: 'Bad role', email: 'bad@test.test', password: password, role: 'admin' }.to_json)
    expect(last_response.status).to eq(400), last_response.body
    delete('/sessions/current', {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get '/sessions'
    expect(json['user']).to be_nil
    post('/sessions', { email: 'owner@test.test', password: 'wrong' }.to_json)
    expect(last_response.status).to eq(401), last_response.body
    post('/accounts', { name: 'New member', email: 'new@test.test', password: password }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    expect(json['user']['role']).to eq('member')
  end
  let(:domain) { Booking }
  let(:day) { (Date.today + 7).to_s }
  let(:resource) { create_resource }
  let(:attrs) { { resource_id: resource, date: day, start_time: '10:00', end_time: '11:00', purpose: 'Private workshop' } }

  it 'allows touching intervals and repeated use after cancellation' do
    first = book

    book(attrs.merge(start_time: '11:00', end_time: '12:00'))
    delete("/bookings/#{first['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['booking']['status']).to eq('cancelled')
    book
    post("/bookings/#{first['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(409), last_response.body
  end

  it 'uses Zurich daylight saving and rejects nonexistent or ambiguous local times' do
    expect(domain.local_time(Date.new(2027, 1, 15), 600).hour).to eq(9)
    expect(domain.local_time(Date.new(2027, 7, 15), 600).hour).to eq(8)
    expect { domain.local_time(Date.new(2027, 3, 28), 150) }.to raise_error(MK::ValidationError)
    expect { domain.local_time(Date.new(2026, 10, 25), 150) }.to raise_error(MK::ValidationError)
  end

  it 'exposes only occupied times publicly and scopes cancellation and histories' do
    first = book
    login('other@test.test')
    get '/bookings'
    expect(json['bookings']).to eq([])
    delete("/bookings/#{first['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
    delete('/sessions/current', {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get '/availability', resource_id: resource, date: day
    expect(json['events'].first['label']).to eq('Reserved')
    expect(last_response.body).not_to include('Private workshop', 'user_id', 'purpose', 'email')
    get '/bookings'
    expect(last_response.status).to eq(401)
    login('admin@test.test')
    get '/bookings'
    expect(json['bookings'].first['member_name']).to eq('owner')
    delete("/bookings/#{first['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
  end

  it 'protects maintenance blocks and prevents booking across them' do
    post('/blocks', attrs.merge(reason: 'Audio maintenance').to_json)
    expect(last_response.status).to eq(403), last_response.body
    book
    login('admin@test.test')
    post('/blocks', attrs.merge(reason: 'Audio maintenance').to_json)
    expect(last_response.status).to eq(409), last_response.body
    post('/blocks', attrs.merge(start_time: '12:00', end_time: '13:00', reason: 'Audio maintenance').to_json)
    expect(last_response.status).to eq(201), last_response.body
    block = json['block']
    login
    post('/bookings', attrs.merge(start_time: '12:15', end_time: '12:30').to_json)
    expect(last_response.status).to eq(409), last_response.body
    delete("/blocks/#{block['id']}", {}.to_json)
    expect(last_response.status).to eq(403), last_response.body
    login('admin@test.test')
    post("/blocks/#{block['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    book(attrs.merge(start_time: '12:15', end_time: '12:30'))
  end

  it 'manages versioned resources, validates rules and protects existing bookings' do
    resource
    patch("/manage_resources/#{resource}", { version: 1, name: 'New name' }.to_json)
    expect(last_response.status).to eq(403), last_response.body
    book
    login('admin@test.test')
    patch("/manage_resources/#{resource}", { version: 1, opening_hours: [] }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    patch("/manage_resources/#{resource}", { version: 1, opening_hours: [{ weekday: 1, opens: 1000, closes: 500 }] }.to_json)
    expect(last_response.status).to eq(422), last_response.body
    put("/manage_resources/#{resource}", { version: 1, name: 'Updated studio' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['resource']['version']).to eq(2)
    patch("/manage_resources/#{resource}", { version: 1, name: 'Stale edit' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    post("/manage_resources/#{resource}", { version: 2, active: false }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get '/resources'
    expect(json['total']).to eq(0)
    post('/bookings', attrs.merge(start_time: '14:00', end_time: '15:00').to_json)
    expect(last_response.status).to eq(404), last_response.body
    get '/bookings'
    expect(json['bookings'].length).to eq(1)
  end

  it 'creates a resource with explicit opening hours' do
    login('admin@test.test')
    post('/manage_resources', { name: 'New studio', description: 'A newly opened recording studio.', kind: 'podcast', capacity: 2, amenities: 'Mic',
                                image_url: 'podcast', opening_hours: [{ weekday: 1, opens: 480, closes: 1080 }] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
  end

  it 'bounds resource paging and filters across records' do
    resource
    get '/resources', q: 'Test', kind: 'meeting', limit: 1
    expect(json['total']).to eq(1)
    get '/resources', limit: 1001
    expect(last_response.status).to eq(400)
    get '/availability', resource_id: resource, date: day
    expect(json['slots'].count).to eq(48)
  end

  it 'scopes nested creation through the resource URL instead of body identifiers' do
    post("/resources/#{resource}/bookings", attrs.merge(resource_id: 99_999).to_json)
    expect(last_response.status).to eq(201), last_response.body
    row = json['booking']
    expect(row['resource_id']).to eq(resource)
    post("/resources/99999/bookings", attrs.to_json)
    expect(last_response.status).to eq(404), last_response.body
  end

  it 'rejects a contained booking' do
    book
    post('/bookings', attrs.merge(start_time: '10:15', end_time: '10:45').to_json)
    expect(last_response.status).to eq(409)
    expect(db[:bookings].count).to eq(1)
  end

  it 'rejects an overlapping start' do
    book
    post('/bookings', attrs.merge(start_time: '09:45', end_time: '10:15').to_json)
    expect(last_response.status).to eq(409)
    expect(db[:bookings].count).to eq(1)
  end

  it 'rejects an overlapping end' do
    book
    post('/bookings', attrs.merge(start_time: '10:45', end_time: '11:15').to_json)
    expect(last_response.status).to eq(409)
    expect(db[:bookings].count).to eq(1)
  end

  it 'rejects an enclosing booking' do
    book
    post('/bookings', attrs.merge(start_time: '09:00', end_time: '12:00').to_json)
    expect(last_response.status).to eq(409)
    expect(db[:bookings].count).to eq(1)
  end

  it 'rejects impossible dates' do
    post('/bookings', attrs.merge(date: '2026-02-30').to_json)
    expect([400, 422]).to include(last_response.status), last_response.body
    expect(db[:bookings].count).to eq(0)
  end

  it 'rejects malformed dates' do
    post('/bookings', attrs.merge(date: 'bad').to_json)
    expect([400, 422]).to include(last_response.status), last_response.body
    expect(db[:bookings].count).to eq(0)
  end

  it 'rejects past dates' do
    post('/bookings', attrs.merge(date: (Date.today - 1).to_s).to_json)
    expect([400, 422]).to include(last_response.status), last_response.body
    expect(db[:bookings].count).to eq(0)
  end

  it 'rejects dates beyond the horizon' do
    post('/bookings', attrs.merge(date: (Date.today + 370).to_s).to_json)
    expect([400, 422]).to include(last_response.status), last_response.body
    expect(db[:bookings].count).to eq(0)
  end

  it 'rejects unaligned minutes' do
    post('/bookings', attrs.merge(start_time: '10:01').to_json)
    expect([400, 422]).to include(last_response.status), last_response.body
    expect(db[:bookings].count).to eq(0)
  end

  it 'rejects reversed intervals' do
    post('/bookings', attrs.merge(end_time: '09:00').to_json)
    expect([400, 422]).to include(last_response.status), last_response.body
    expect(db[:bookings].count).to eq(0)
  end

  it 'rejects starts before opening' do
    post('/bookings', attrs.merge(start_time: '07:45').to_json)
    expect([400, 422]).to include(last_response.status), last_response.body
    expect(db[:bookings].count).to eq(0)
  end

  it 'rejects ends after closing' do
    post('/bookings', attrs.merge(end_time: '21:00').to_json)
    expect([400, 422]).to include(last_response.status), last_response.body
    expect(db[:bookings].count).to eq(0)
  end

  it 'persists a partial PUT and advances the resource version once' do
    login('admin@test.test')
    put("/manage_resources/#{resource}", { version: 1, name: 'Updated studio' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:resources][id: resource]).to include(name: 'Updated studio', version: 2, capacity: 6)
    expect(db[:opening_hours].where(resource_id: resource).count).to eq(7)
    expect(json['resource']['name']).to eq('Updated studio')
  end

  it 'persists false through legacy POST without losing opening hours' do
    login('admin@test.test')
    post("/manage_resources/#{resource}", { version: 1, active: false }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:resources][id: resource]).to include(active: false, version: 2)
    expect(db[:opening_hours].where(resource_id: resource).count).to eq(7)
  end

  it 'cancels an owned booking through legacy POST and retains its history' do
    row = book
    post("/bookings/#{row['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:bookings][id: row['id']]).to include(status: 'cancelled', purpose: attrs[:purpose])
    expect(json['booking']['status']).to eq('cancelled')
  end
end
