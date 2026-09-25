# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Sample 20 complete workflows' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp20::ROOT, 'config.ru')) }
  let(:db) { DB }
  let(:auth) { Auth }
  let(:password) { 'example123456' }
  def json = JSON.parse(last_response.body)

  def login(name = 'owner')
    post('/sessions', { email: "#{name}@test.test", password: password }.to_json)
    expect(last_response.status).to eq(200), last_response.body
  end
  before do
    [:growth_entries, :care_logs, :plants, :uploads, :sessions, :users].each { |table| db[table].delete }
    auth.instance_variable_set(:@attempts, {})
    encoded = auth.hash_password(password)
    %w[owner other admin].each do |name|
      db[:users].insert(name: name, email: "#{name}@test.test", password_hash: encoded, role: name == 'admin' ? 'admin' : 'member', created_at: Time.now.utc)
    end
    header 'CONTENT_TYPE', 'application/json'
    login
  end
  it 'uses local sessions without exposing hashes or allowing privilege escalation' do
    expect(json['user']).not_to have_key('password_hash')
    post('/accounts', { name: 'Bad', email: 'bad@test.test', password: password, role: 'admin' }.to_json)
    expect(last_response.status).to eq(400), last_response.body
    delete('/sessions/current', {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get '/sessions'
    expect(json['user']).to be_nil
    post('/sessions', { email: 'owner@test.test', password: 'bad' }.to_json)
    expect(last_response.status).to eq(401), last_response.body
    post('/accounts', { name: 'New', email: 'new@test.test', password: password }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    expect(json['user']['role']).to eq('member')
  end
  def plant
    post('/plants', { name: 'Milo', species: 'Monstera', location: 'Studio', acquired_on: (Date.today - 10).to_s, water_every: 7, feed_every: 30 }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['plant']
  end
  it 'derives due dates from the latest care and recalculates after undo, including backdated logs' do
    row = plant
    expect(row['needs_water']).to eq(true)
    post('/care_logs', { plant_id: row['id'], kind: 'water', date: Date.today.to_s }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    first = json
    expect(first['plant']['needs_water']).to eq(false)
    expect(first['plant']['water_due']).to eq((Date.today + 7).to_s)
    post('/care_logs', { plant_id: row['id'], kind: 'water', date: (Date.today - 2).to_s }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    expect(json['plant']['water_due']).to eq((Date.today + 7).to_s)
    post('/care_logs', { plant_id: row['id'], kind: 'water', date: Date.today.to_s }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    delete("/care_logs/#{first['care_log']['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get "/plants/#{row['id']}"
    expect(json['plant']['water_due']).to eq((Date.today + 5).to_s)
    get '/plants?status=due'
    expect(json['plants']).to eq([])
  end
  it 'scopes plants care history and growth to the owner, against another member' do
    row = plant
    post('/growth_entries', { plant_id: row['id'], title: 'New leaf', date: Date.today.to_s, height_cm: 50 }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    growth = json['growth_entry']
    login('other')
    get "/plants/#{row['id']}"
    expect(last_response.status).to eq(404)
    post('/care_logs', { plant_id: row['id'], kind: 'water', date: Date.today.to_s }.to_json)
    expect(last_response.status).to eq(404), last_response.body
    delete("/growth_entries/#{growth['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
    get '/plants'
    expect(json['total']).to eq(0)
  end

  it 'scopes plants care history and growth to the owner, against an administrator' do
    row = plant
    post('/growth_entries', { plant_id: row['id'], title: 'New leaf', date: Date.today.to_s, height_cm: 50 }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    growth = json['growth_entry']
    login('admin')
    get "/plants/#{row['id']}"
    expect(last_response.status).to eq(404)
    post('/care_logs', { plant_id: row['id'], kind: 'water', date: Date.today.to_s }.to_json)
    expect(last_response.status).to eq(404), last_response.body
    delete("/growth_entries/#{growth['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
    get '/plants'
    expect(json['total']).to eq(0)
  end

  it 'supports real and legacy writes, detects stale edits, and archives without losing history' do
    row = plant
    put("/plants/#{row['id']}", { version: 1, name: 'Milo II' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    post("/plants/#{row['id']}", { version: 1, name: 'Stale' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    patch("/plants/#{row['id']}", { version: 2, archived: true }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    post('/care_logs', { plant_id: row['id'], kind: 'water', date: Date.today.to_s }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    get '/plants'
    expect(json['total']).to eq(0)
    get '/plants?status=archived'
    expect(json['total']).to eq(1)
    patch("/plants/#{row['id']}", { version: 3, archived: false }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    post("/plants/#{row['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(db[:plants].count).to eq(0)
  end

  it 'rejects a zero care interval without partially renaming the plant' do
    row = plant
    patch("/plants/#{row['id']}", { version: 1, name: 'Invalid', water_every: 0 }.to_json)
    expect(last_response.status).to eq(422)
    expect(db[:plants][id: row['id']]).to include(name: 'Milo', water_every: 7, version: 1)
  end

  it 'rejects care dates in the future without storing a log' do
    row = plant
    post('/care_logs', { plant_id: row['id'], kind: 'water', date: (Date.today + 1).to_s }.to_json)
    expect(last_response.status).to eq(422)
    expect(db[:care_logs].count).to eq(0)
  end

  it 'rejects care before plant acquisition without storing a log' do
    row = plant
    post('/care_logs', { plant_id: row['id'], kind: 'water', date: (Date.today - 20).to_s }.to_json)
    expect(last_response.status).to eq(422)
    expect(db[:care_logs].count).to eq(0)
  end

  it 'rejects negative growth height without changing the milestone or its version' do
    row = plant
    post('/growth_entries', { plant_id: row['id'], title: 'New leaf', date: Date.today.to_s, height_cm: 50 }.to_json)
    expect(last_response.status).to eq(201)
    growth = json['growth_entry']
    patch("/growth_entries/#{growth['id']}", { version: 1, height_cm: -1 }.to_json)
    expect(last_response.status).to eq(422)
    expect(db[:growth_entries][id: growth['id']]).to include(height_cm: 50, version: 1)
  end

  it 'persists growth height through PUT and removes the milestone with DELETE' do
    row = plant
    post('/growth_entries', { plant_id: row['id'], title: 'New leaf', date: Date.today.to_s, height_cm: 50 }.to_json)
    expect(last_response.status).to eq(201)
    growth = json['growth_entry']
    put("/growth_entries/#{growth['id']}", { version: 1, height_cm: 55 }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:growth_entries][id: growth['id']]).to include(height_cm: 55, title: 'New leaf', version: 2)
    delete("/growth_entries/#{growth['id']}", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:growth_entries].count).to eq(0)
  end

  it 'filters plants by name and location' do
    row = plant
    get('/plants?q=Mil&location=Studio')
    expect(last_response.status).to eq(200)
    expect(json['total']).to eq(1)
    expect(json['plants'].map { |record| record['id'] }).to eq([row['id']])
  end

  it 'rejects a plant page limit above one hundred' do
    get('/plants?limit=101')
    expect(last_response.status).to eq(400)
  end

  it 'keeps plant images private and rejects another owner’s upload' do
    bytes = "\x89PNG\r\n\x1a\n\0\0\0\rIHDR".b + 'x' * 20
    post('/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64(bytes)}" }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    url = json['image_url']
    login('other')
    get url
    expect(last_response.status).to eq(404)
    row = plant
    patch("/plants/#{row['id']}", { version: 1, image_url: url }.to_json)
    expect(last_response.status).to eq(422), last_response.body
    post('/uploads', { data: 'data:image/png;base64,aW52YWxpZA==' }.to_json)
    expect(last_response.status).to eq(400), last_response.body
  end
  it 'persists a plant edit through legacy POST while preserving omitted fields' do
    row = plant
    post("/plants/#{row['id']}", { version: 1, name: 'Milo II' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:plants][id: row['id']]).to include(name: 'Milo II', species: 'Monstera', water_every: 7, archived: false, version: 2)
    get("/plants/#{row['id']}")
    expect(json['plant']).to include('name' => 'Milo II', 'version' => 2)
  end

  it 'keeps the original plant when growth PUT contains a different plant ID' do
    row = plant
    other = plant
    post('/growth_entries', { plant_id: row['id'], title: 'New leaf', date: Date.today.to_s, height_cm: 50 }.to_json)
    expect(last_response.status).to eq(201)
    growth = json['growth_entry']
    put("/growth_entries/#{growth['id']}", { version: 1, plant_id: other['id'], title: 'Unfurled' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:growth_entries][id: growth['id']]).to include(plant_id: row['id'], title: 'Unfurled', height_cm: 50, version: 2)
  end

  it 'persists growth edits and deletion through legacy POST' do
    row = plant
    post('/growth_entries', { plant_id: row['id'], title: 'New leaf', date: Date.today.to_s, height_cm: 50 }.to_json)
    expect(last_response.status).to eq(201)
    growth = json['growth_entry']
    post("/growth_entries/#{growth['id']}", { version: 1, height_cm: 55 }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:growth_entries][id: growth['id']]).to include(title: 'New leaf', height_cm: 55, version: 2)
    post("/growth_entries/#{growth['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:growth_entries].count).to eq(0)
  end

  it 'cascades plant DELETE to care and growth records' do
    row = plant
    post('/care_logs', { plant_id: row['id'], kind: 'water', date: Date.today.to_s }.to_json)
    expect(last_response.status).to eq(201)
    post('/growth_entries', { plant_id: row['id'], title: 'New leaf', date: Date.today.to_s }.to_json)
    expect(last_response.status).to eq(201)
    delete("/plants/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:plants].count).to eq(0)
    expect(db[:care_logs].count).to eq(0)
    expect(db[:growth_entries].count).to eq(0)
  end
end
