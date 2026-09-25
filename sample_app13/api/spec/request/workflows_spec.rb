# frozen_string_literal: true

require_relative '../spec_helper'

describe 'pinpoint workflows' do
  def json = JSON.parse(last_response.body)

  def login(email='owner@test.test')
    post('/sessions', { email: email, password: password }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    json
  end

  def submission(values=attributes)
    post('/submissions', values.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['submission']
  end

  def approve(id)
    login('admin@test.test')
    patch("/submissions/#{id}", { status: 'approved', review_note: 'Checked and approved' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    json['submission']
  end

  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp13::ROOT, 'config.ru')) }
  let(:db) { DB }
  let(:auth) { Auth }
  let(:password) { 'example123456' }

  before do
    [:submissions, :place_amenities, :places, :amenities, :uploads, :sessions, :users].each { |table| db[table].delete }
    auth.instance_variable_set(:@attempts, {})
    %w[owner other admin].each do |name|
      db[:users].insert(name: name, email: "#{name}@test.test", password_hash: auth.hash_password(password), role: name == 'admin' ? 'admin' : 'member', created_at: Time.now.utc)
    end
    header 'CONTENT_TYPE', 'application/json'
    login
    db[:uploads].insert(id: 'a' * 32, user_id: db[:users][email: 'owner@test.test'][:id], content_type: 'image/png', data: Sequel.blob('fixture image'))
  end

  it 'protects local accounts and revokes sessions' do
    expect(json['user']).not_to have_key('password_hash')
    post('/accounts', { name: 'Escalation', email: 'bad@test.test', password: password, role: 'admin' }.to_json)
    expect(last_response.status).to eq(400), last_response.body
    delete('/sessions/current', {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get '/sessions'
    expect(json['user']).to be_nil
    post('/sessions', { email: 'owner@test.test', password: 'incorrect' }.to_json)
    expect(last_response.status).to eq(401), last_response.body
    post('/accounts', { name: 'New member', email: 'new@test.test', password: password }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    expect(json['user']['role']).to eq('member')
  end

  it 'requires authenticated, valid local uploads' do
    post('/uploads', { data: 'data:image/png;base64,ZmFrZSBpbWFnZSBieXRlcw==' }.to_json)
    expect(last_response.status).to eq(400), last_response.body
    data = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aF1sAAAAASUVORK5CYII='
    post('/uploads', { data: data }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    result = json
    get result['image_url']
    expect(last_response.status).to eq(200)
    expect(last_response.headers['x-content-type-options']).to eq('nosniff')
    delete('/sessions/current', {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    post('/uploads', { data: data }.to_json)
    expect(last_response.status).to eq(401), last_response.body
  end
  let(:attributes) do
    { name: 'The quiet corner', description: 'A peaceful neighborhood cafe with comfortable work tables.', category: 'cafes', latitude: 47.38, longitude: 8.53,
      opening_notes: 'Monday to Friday, 9 to 5', accessibility: 'Step-free front entrance', photos: ["/uploads/#{'a' * 32}"], amenities: ['Wi-Fi', 'Power outlets'] }
  end

  it 'publishes only approved submissions and records review history' do
    row = submission
    get '/places'
    expect(json['total']).to eq(0)
    patch("/submissions/#{row['id']}", { status: 'approved' }.to_json)
    expect(last_response.status).to eq(403), last_response.body
    result = approve(row['id'])
    get "/places/#{result['place_id']}"
    expect(json['place']['name']).to eq(attributes[:name])
    expect(last_response.body).not_to include('review_note', 'owner@test.test')
    expect(json['place']['amenities']).to contain_exactly('Wi-Fi', 'Power outlets')
    patch("/submissions/#{row['id']}", { status: 'approved' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    get '/submissions'
    expect(json['submissions'].first['review_note']).to eq('Checked and approved')
  end

  it 'keeps suggested edits private until approval and prevents lost updates' do
    place_id = approve(submission['id'])['place_id']
    login
    first = submission(attributes.merge(place_id: place_id, base_version: 1, name: 'First proposed name'))
    second = submission(attributes.merge(place_id: place_id, base_version: 1, name: 'Second proposed name'))
    get "/places/#{place_id}"
    expect(json['place']['name']).to eq(attributes[:name])
    approve(first['id'])
    patch("/submissions/#{second['id']}", { status: 'approved' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    get "/places/#{place_id}"
    expect(json['place']['name']).to eq('First proposed name')
    login
    post('/submissions', attributes.merge(place_id: place_id, base_version: 1).to_json)
    expect(last_response.status).to eq(409), last_response.body
  end

  it 'scopes submission history and handles rejection without changing public data' do
    row = submission
    login('other@test.test')
    get '/submissions'
    expect(json['submissions']).to eq([])
    login('admin@test.test')
    put("/submissions/#{row['id']}", { status: 'rejected', review_note: 'Please verify the hours.' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get '/places'
    expect(json['total']).to eq(0)
    login
    get '/submissions'
    expect(json['submissions'].first['status']).to eq('rejected')
    expect(json['submissions'].first['review_note']).to include('hours')
  end

  it 'rejects out-of-range latitude' do
    post('/submissions', attributes.merge(latitude: 91).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:submissions].count).to eq(0)
  end

  it 'rejects out-of-range longitude' do
    post('/submissions', attributes.merge(longitude: 181).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:submissions].count).to eq(0)
  end

  it 'rejects unsupported categories' do
    post('/submissions', attributes.merge(category: 'fake').to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:submissions].count).to eq(0)
  end

  it 'rejects unknown amenities' do
    post('/submissions', attributes.merge(amenities: ['Unknown']).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:submissions].count).to eq(0)
  end

  it 'rejects remote photographs' do
    post('/submissions', attributes.merge(photos: ['https://evil.test/x.png']).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:submissions].count).to eq(0)
  end

  it 'rejects another member’s photograph' do
    login('other@test.test')
    post('/submissions', attributes.to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:submissions].count).to eq(0)
  end

  it 'combines bounding boxes, category, amenity intersection, search and paging' do
    approve(submission['id'])
    get '/places', west: '8.5', south: '47.3', east: '8.6', north: '47.4', category: 'cafes', amenities: 'Wi-Fi,Power outlets', q: 'quiet', limit: '1'
    expect(json['total']).to eq(1)
    get '/places', west: '9', south: '47', east: '10', north: '48'
    expect(json['total']).to eq(0)
    get '/places', amenities: 'Quiet space'
    expect(json['total']).to eq(0)
    get '/places', west: 'NaN', south: '47', east: '10', north: '48'
    expect(last_response.status).to eq(400)
    get '/places', west: '8'
    expect(last_response.status).to eq(400)
    get '/places', offset: '1'
    expect(json['places']).to eq([])
    get '/places', limit: '-1'
    expect(last_response.status).to eq(400)
  end

  it 'handles antimeridian bounds without dropping search or amenity filters' do
    row = submission(attributes.merge(longitude: 179.5))
    approve(row['id'])
    get '/places', west: '170', south: '40', east: '-170', north: '50', q: 'quiet', amenities: 'Wi-Fi'
    expect(json['total']).to eq(1)
    get '/places', west: '170', south: '40', east: '-170', north: '50', q: 'no-match'
    expect(json['total']).to eq(0)
  end

  it 'allows only administrators to remove a place from the public map' do
    id = approve(submission['id'])['place_id']
    login
    patch("/manage_places/#{id}", { visible: false }.to_json)
    expect(last_response.status).to eq(403), last_response.body
    login('admin@test.test')
    patch("/manage_places/#{id}", { visible: false }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get "/places/#{id}"
    expect(last_response.status).to eq(404)
    get '/places'
    expect(json['total']).to eq(0)
    post("/manage_places/#{id}", { visible: true }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get "/places/#{id}"
    expect(last_response.status).to eq(200)
  end

  it 'approves a submission through PUT with one canonical save' do
    row = submission
    login('admin@test.test')
    expect_any_instance_of(Place).to receive(:save).once.and_call_original
    put("/submissions/#{row['id']}", { status: 'approved' }.to_json)
    expect(last_response.status).to eq(200)
    place = Place[json['submission']['place_id']]
    expect(place.values).to include(name: attributes[:name], version: 1)
    expect(db[:submissions][id: row['id']][:status]).to eq('approved')
  end

  it 'persists a rejection through legacy POST without publishing a place' do
    row = submission
    login('admin@test.test')
    post("/submissions/#{row['id']}", { status: 'rejected', review_note: 'Verify access' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:submissions][id: row['id']]).to include(status: 'rejected', review_note: 'Verify access')
    expect(Place.count).to eq(0)
  end

  it 'preserves false visibility through PUT and advances the version once' do
    id = approve(submission['id'])['place_id']
    put("/manage_places/#{id}", { visible: false }.to_json)
    expect(last_response.status).to eq(200)
    expect(Place[id].values).to include(visible: false, version: 2)
    get("/places/#{id}")
    expect(last_response.status).to eq(404)
  end
end
