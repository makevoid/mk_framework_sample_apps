# frozen_string_literal: true

require_relative '../spec_helper'

describe 'reboot workflows' do
  def json = JSON.parse(last_response.body)

  def login(email='owner@test.test')
    post('/sessions', { email: email, password: password }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    json
  end

  def listing
    post('/manage_listings', attributes.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['listing']
  end

  def publish(id)
    login('admin@test.test')
    patch("/manage_listings/#{id}", { status: 'published' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    json
  end

  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp12::ROOT, 'config.ru')) }
  let(:db) { DB }
  let(:auth) { Auth }
  let(:password) { 'example123456' }

  before do
    [:reports, :inquiries, :saved_searches, :favorites, :photos, :listings, :uploads, :sessions, :users].each { |table| db[table].delete }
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
    { title: 'A useful phone', description: 'A carefully maintained phone with its original charger.', category: 'phones', brand: 'Example', price_cents: 30_000, condition: 'Good',
      town: 'Zurich', neighborhood: 'Kreis 4', pickup: 'Flexible', status: 'pending', specs: { storage: '256 GB', battery_health: '90' }, photos: ["/uploads/#{'a' * 32}"] }
  end

  it 'keeps pending data private and scopes writes to owners' do
    item = listing
    get '/listings'
    expect(json['total']).to eq(0)
    get "/listings/#{item['id']}"
    expect(last_response.status).to eq(404)
    patch("/manage_listings/#{item['id']}", { status: 'published' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    login('other@test.test')
    patch("/manage_listings/#{item['id']}", { title: 'Stolen' }.to_json)
    expect(last_response.status).to eq(404), last_response.body
    get "/manage_listings/#{item['id']}"
    expect(last_response.status).to eq(404)
    publish(item['id'])
    get "/listings/#{item['id']}"
    expect(json['listing']).not_to have_key('review_note')
    expect(last_response.body).not_to include('owner@test.test', 'password_hash')
  end

  it 'enforces transitions and re-reviews edited public content' do
    item = listing
    publish(item['id'])
    login
    patch("/manage_listings/#{item['id']}", { status: 'reserved' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['listing']['status']).to eq('reserved')
    put("/manage_listings/#{item['id']}", { title: 'Updated phone name' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['listing']['status']).to eq('pending')
    publish(item['id'])
    login
    post("/manage_listings/#{item['id']}", { status: 'sold' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['listing']['status']).to eq('sold')
    patch("/manage_listings/#{item['id']}", { status: 'reserved' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
  end

  it 'rejects missing category specifications' do
    post('/manage_listings', attributes.merge(specs: { cpu: 'M2' }).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:listings].count).to eq(0)
  end

  it 'rejects negative prices' do
    post('/manage_listings', attributes.merge(price_cents: -1).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:listings].count).to eq(0)
  end

  it 'rejects unsupported towns' do
    post('/manage_listings', attributes.merge(town: 'Elsewhere').to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:listings].count).to eq(0)
  end

  it 'rejects out-of-range battery health' do
    post('/manage_listings', attributes.merge(specs: { storage: '256 GB', battery_health: '999' }).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:listings].count).to eq(0)
  end

  it 'rejects another member’s photograph' do
    login('other@test.test')
    post('/manage_listings', attributes.to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:listings].count).to eq(0)
  end

  it 'combines server filters and bounds pagination' do
    item = listing
    publish(item['id'])
    get '/listings', category: 'phones', brand: 'Example', town: 'Zurich', min_price: '20000', max_price: '40000', q: 'useful', limit: '1'
    expect(json['total']).to eq(1)
    expect(json['listings'].size).to eq(1)
    get '/listings', min_price: '40000'
    expect(json['total']).to eq(0)
    get '/listings', max_price: 'broken'
    expect(last_response.status).to eq(400)
    get '/listings', limit: '-1'
    expect(last_response.status).to eq(400)
    get '/listings', offset: '1'
    expect(json['listings']).to eq([])
  end

  it 'persists private favorites and permits only owned removal' do
    item = listing
    publish(item['id'])
    login('other@test.test')
    post('/favorites', { listing_id: item['id'] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    post('/favorites', { listing_id: item['id'] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    get '/favorites'
    expect(json['total']).to eq(1)
    login
    get '/favorites'
    expect(json['total']).to eq(0)
    login('other@test.test')
    delete("/favorites/#{item['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get '/favorites'
    expect(json['total']).to eq(0)
  end

  it 'persists private saved searches and permits only owned removal' do
    post('/saved_searches', { name: 'Zurich phones', filters: { category: 'phones', town: 'Zurich' } }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    search = json['searches'].first
    login('other@test.test')
    delete("/saved_searches/#{search['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
    login
    delete("/saved_searches/#{search['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['searches']).to eq([])
    post('/saved_searches', { name: 'Bad', filters: { min_price: 'bad' } }.to_json)
    expect(last_response.status).to eq(400), last_response.body
  end

  it 'keeps inquiries between buyer and seller and restricts replies' do
    item = listing
    publish(item['id'])
    login('other@test.test')
    post('/inquiries', { listing_id: item['id'], message: 'Could I collect this Saturday?' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    id = json['inquiries'].first['id']
    patch("/inquiries/#{id}", { reply: 'Pretend seller' }.to_json)
    expect(last_response.status).to eq(403), last_response.body
    login('admin@test.test')
    get '/inquiries'
    expect(json['inquiries']).to eq([])
    login
    get '/inquiries'
    expect(json['inquiries'].first['message']).to include('Saturday')
    patch("/inquiries/#{id}", { reply: 'Saturday at noon works.' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    login('other@test.test')
    get '/inquiries'
    expect(json['inquiries'].first['reply']).to include('noon')
    delete('/sessions/current', {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get '/inquiries'
    expect(last_response.status).to eq(401)
  end

  it 'lets admins moderate reports and hide listings' do
    item = listing
    publish(item['id'])
    login('other@test.test')
    post('/reports', { listing_id: item['id'], reason: 'The description seems misleading.' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    get '/reports'
    expect(last_response.status).to eq(403)
    login('admin@test.test')
    get '/reports'
    id = json['reports'].first['id']
    patch("/manage_listings/#{item['id']}", { status: 'hidden', review_note: 'Needs correction' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    patch("/reports/#{id}", { status: 'resolved' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['reports']).to eq([])
    get "/listings/#{item['id']}"
    expect(last_response.status).to eq(404)
  end

  it 'persists a partial PUT once while retaining specifications and photographs' do
    item = listing
    expect_any_instance_of(Listing).to receive(:save).once.and_call_original
    put("/manage_listings/#{item['id']}", { title: 'Updated phone', price_cents: 0 }.to_json)
    expect(last_response.status).to eq(200)
    expect(Listing[item['id']].values).to include(title: 'Updated phone', price_cents: 0)
    get("/manage_listings/#{item['id']}")
    expect(json['listing']).to include('specs' => attributes[:specs].transform_keys(&:to_s), 'photos' => attributes[:photos])
  end

  it 'persists legacy POST updates without replacing omitted fields' do
    item = listing
    post("/manage_listings/#{item['id']}", { title: 'Legacy phone' }.to_json)
    expect(last_response.status).to eq(200)
    expect(Listing[item['id']].values).to include(title: 'Legacy phone', description: attributes[:description])
  end

  it 'removes an owned saved search through legacy POST' do
    post('/saved_searches', { name: 'Phones', filters: { category: 'phones' } }.to_json)
    expect(last_response.status).to eq(201)
    id = json['searches'].first['id']
    post("/saved_searches/#{id}/delete", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(json['searches']).to eq([])
    expect(db[:saved_searches][id: id]).to be_nil
  end
end
