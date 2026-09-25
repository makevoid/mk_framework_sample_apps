# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Sample 19 complete workflows' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp19::ROOT, 'config.ru')) }
  let(:db) { DB }
  let(:auth) { Auth }
  let(:password) { 'example123456' }
  def json = JSON.parse(last_response.body)

  def login(name = 'owner')
    post('/sessions', { email: "#{name}@test.test", password: password }.to_json)
    expect(last_response.status).to eq(200), last_response.body
  end
  before do
    [:saved_entries, :observations, :collections, :entries, :uploads, :sessions, :users].each { |table| db[table].delete }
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
  def entry
    db[:entries].insert(date: Date.new(2024, 1, 1), title: 'A galaxy', explanation: 'Light from distant stars.', media_type: 'image', url: 'https://apod.nasa.gov/example.jpg',
                        copyright: 'Test credit', fetched_at: Time.now.utc)
  end

  def collection
    post('/collections', { name: 'Galaxies', description: 'Far away' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['collection']
  end
  it 'serves a cached discovery date without calling NASA' do
    key = entry
    expect(NASA).not_to receive(:fetch)
    get '/discovery?date=2024-01-01'
    expect(json['source']).to eq('cache')
    expect(json['entries'].first['id']).to eq(key)
  end
  it 'caches normalized provider responses, distinguishes videos, and returns fallback warnings' do
    day = Date.new(2024, 1, 2)
    raw = { 'date' => day.to_s, 'title' => 'Video', 'explanation' => 'Watch this', 'media_type' => 'video', 'url' => 'https://www.youtube.com/watch?v=example',
            'copyright' => 'Original creator' }
    normalized = NASA.normalize(raw, day, day)
    allow(NASA).to receive(:fetch).and_return([normalized])
    get '/discovery?date=2024-01-02'
    expect(json['source']).to eq('NASA')
    expect(json['entries'].first['media_type']).to eq('video')
    expect(json['entries'].first['copyright']).to eq('Original creator')
    allow(NASA).to receive(:fetch).and_raise(NASA::Unavailable, 'Temporarily unavailable')
    get '/discovery?start_date=2024-01-02&end_date=2024-01-03'
    expect(json['warning']).to eq('Temporarily unavailable')
    expect(json['entries'].length).to eq(1)
    expect { NASA.normalize(raw.merge('url' => 'javascript:alert(1)'), day, day) }.to raise_error(NASA::Unavailable)
  end
  it 'keeps collections and annotations private, prevents duplicate saves, and checks versions' do
    key = entry
    group = collection
    post('/saved_entries', { collection_id: group['id'], entry_id: key, notes: 'My note' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    saved = json['saved_entry']
    post('/saved_entries', { collection_id: group['id'], entry_id: key }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    login('other')
    get "/collections/#{group['id']}"
    expect(last_response.status).to eq(404)
    patch("/saved_entries/#{saved['id']}", { notes: 'Stolen', version: 1 }.to_json)
    expect(last_response.status).to eq(404), last_response.body
    post('/saved_entries', { collection_id: group['id'], entry_id: key }.to_json)
    expect(last_response.status).to eq(404), last_response.body
    login
    put("/saved_entries/#{saved['id']}", { notes: 'Updated', version: 1 }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    post("/saved_entries/#{saved['id']}", { notes: 'Stale', version: 1 }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    post("/collections/#{group['id']}", { name: 'New name', version: 1 }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    delete("/collections/#{group['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(db[:saved_entries].count).to eq(0)
    expect(db[:entries].count).to eq(1)
  end
  it 'creates edits and deletes observations while keeping uploads and logs private' do
    bytes = "\x89PNG\r\n\x1a\n\0\0\0\rIHDR".b + 'x' * 20
    post('/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64(bytes)}" }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    url = json['image_url']
    post('/observations', { title: 'Clear night', date: Date.today.to_s, equipment: 'Eyes', conditions: 'Clear', image_url: url }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    row = json['observation']
    login('other')
    get '/observations'
    expect(json['observations']).to eq([])
    get url
    expect(last_response.status).to eq(404)
    delete("/observations/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
    login
    patch("/observations/#{row['id']}", { version: 1, notes: 'Saw Jupiter' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    put("/observations/#{row['id']}", { version: 2, date: (Date.today + 1).to_s }.to_json)
    expect(last_response.status).to eq(422), last_response.body
    post("/observations/#{row['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
  end
  it 'persists a partial collection PUT once and preserves its description' do
    row = collection
    put("/collections/#{row['id']}", { version: 1, name: 'Deep sky' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:collections][id: row['id']]).to include(name: 'Deep sky', description: 'Far away', version: 2)
    get("/collections/#{row['id']}")
    expect(json['collection']).to include('name' => 'Deep sky', 'version' => 2)
  end

  it 'persists saved notes through legacy POST and deletes only the saved link' do
    row = collection
    key = entry
    post('/saved_entries', { collection_id: row['id'], entry_id: key, notes: 'Original' }.to_json)
    expect(last_response.status).to eq(201)
    saved = json['saved_entry']
    post("/saved_entries/#{saved['id']}", { version: 1, notes: 'Revised' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:saved_entries][id: saved['id']]).to include(notes: 'Revised', version: 2)
    delete("/saved_entries/#{saved['id']}", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:saved_entries].count).to eq(0)
    expect(db[:entries].count).to eq(1)
  end

  it 'persists observation PUT edits and preserves omitted equipment' do
    post('/observations', { title: 'Clear night', date: Date.today.to_s, equipment: 'Eyes', conditions: 'Clear' }.to_json)
    expect(last_response.status).to eq(201)
    row = json['observation']
    put("/observations/#{row['id']}", { version: 1, notes: 'Saw Jupiter' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:observations][id: row['id']]).to include(notes: 'Saw Jupiter', equipment: 'Eyes', conditions: 'Clear', version: 2)
  end

  it 'persists observation edits through legacy POST and deletes with DELETE' do
    post('/observations', { title: 'Clear night', date: Date.today.to_s, equipment: 'Eyes', conditions: 'Clear' }.to_json)
    expect(last_response.status).to eq(201)
    row = json['observation']
    post("/observations/#{row['id']}", { version: 1, notes: 'Saw Jupiter' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:observations][id: row['id']]).to include(notes: 'Saw Jupiter', equipment: 'Eyes', version: 2)
    delete("/observations/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:observations].count).to eq(0)
  end

  it 'keeps collections and observations private from other administrators' do
    row = collection
    post('/observations', { title: 'Clear night', date: Date.today.to_s, equipment: 'Eyes', conditions: 'Clear' }.to_json)
    expect(last_response.status).to eq(201)
    observation = json['observation']
    login('admin')
    get("/collections/#{row['id']}")
    expect(last_response.status).to eq(404)
    get('/observations')
    expect(json['observations']).to eq([])
    delete("/observations/#{observation['id']}", {}.to_json)
    expect(last_response.status).to eq(404)
    expect(db[:observations].count).to eq(1)
  end

  it 'rejects discovery ranges longer than seven days before fetching' do
    expect(NASA).not_to receive(:fetch)
    get('/discovery?start_date=2024-01-01&end_date=2024-02-01')
    expect(last_response.status).to eq(400)
  end

  it 'rejects conflicting discovery date and range parameters before fetching' do
    expect(NASA).not_to receive(:fetch)
    get('/discovery?date=2024-01-01&end_date=2024-01-02')
    expect(last_response.status).to eq(400)
  end

  it 'rejects malformed discovery dates before fetching' do
    expect(NASA).not_to receive(:fetch)
    get('/discovery?date=bad')
    expect(last_response.status).to eq(422)
  end
end
