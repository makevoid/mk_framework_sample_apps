# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Sample 18 complete workflows' do
  def json = JSON.parse(last_response.body)

  def login(name = 'owner')
    post('/sessions', { email: "#{name}@test.test", password: password }.to_json)
    expect(last_response.status).to eq(200), last_response.body
  end

  def idea(title = 'Better search')
    post('/requests', { title: title, description: 'Search across all our work.', tag: 'experience' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['request']
  end

  def publish(row, status = 'under_review')
    login('admin')
    patch("/requests/#{row['id']}", { version: row['version'], status: status }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    json['request']
  end
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp18::ROOT, 'config.ru')) }
  let(:db) { DB }
  let(:auth) { Auth }
  let(:password) { 'example123456' }

  before do
    [:history, :comments, :votes, :requests, :releases, :uploads, :sessions, :users].each { |table| db[table].delete }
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

  it 'moderates submissions and author edits, keeps private ideas private, and filters the full dataset' do
    row = idea
    login('other')
    get "/requests/#{row['id']}"
    expect(last_response.status).to eq(404)
    get '/requests'
    expect(json['total']).to eq(0)
    publish(row)
    login
    get '/requests?q=Better&tag=experience'
    expect(json['total']).to eq(1)
    patch("/requests/#{row['id']}", { version: 2, title: 'Changed title' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['request']['status']).to eq('pending')
    login('other')
    get "/requests/#{row['id']}"
    expect(last_response.status).to eq(404)
    patch("/requests/#{row['id']}", { version: 3, status: 'shipped' }.to_json)
    expect(last_response.status).to eq(404), last_response.body
  end
  it 'counts one vote per user, ranks before paging, and supports vote removal' do
    a = publish(idea('One'))
    login
    publish(idea('Two'))
    login
    post('/votes', { request_id: a['id'] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    post('/votes', { request_id: a['id'] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    login('other')
    post('/votes', { request_id: a['id'] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    get '/requests?limit=1'
    expect(json['requests'].first['id']).to eq(a['id'])
    expect(json['requests'].first['votes']).to eq(2)
    delete("/votes/#{a['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['request']['votes']).to eq(1)
  end
  it 'atomically merges comments and deduplicates votes while retaining status history' do
    a = publish(idea('Source'))
    login
    b = publish(idea('Destination'))
    login
    post('/votes', { request_id: a['id'] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    post('/votes', { request_id: b['id'] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    post('/comments', { request_id: a['id'], body: 'Please keep this context' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    comment = json['comment']
    login('other')
    post('/votes', { request_id: a['id'] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    login('admin')
    post('/merges', { source_id: a['id'], target_id: b['id'] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    get "/requests/#{b['id']}"
    expect(json['request']['votes']).to eq(2)
    expect(json['comments'].map { |c| c['id'] }).to include(comment['id'])
    get "/requests/#{a['id']}"
    expect(json['request']['merged_into']).to eq(b['id'])
    expect(json['history'].last['to_status']).to eq('merged')
  end
  it 'supports PATCH PUT and legacy updates, rejects stale versions, and protects comment ownership' do
    row = publish(idea)
    login('other')
    put("/requests/#{row['id']}", { version: 2, title: 'Hijack' }.to_json)
    expect(last_response.status).to eq(403), last_response.body
    login
    put("/requests/#{row['id']}", { version: 2, title: 'New title' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    post("/requests/#{row['id']}", { version: 2, title: 'Stale' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    post('/comments', { request_id: row['id'], body: 'Original' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    comment = json['comment']
    put("/comments/#{comment['id']}", { body: 'Revised' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    login('other')
    delete("/comments/#{comment['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
    login
    post("/comments/#{comment['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
  end
  it 'publishes releases, hides drafts, and links only shipped ideas' do
    row = publish(idea, 'shipped')
    post('/releases', { title: 'First release', body: 'Search is here.', date: Date.today.to_s, published: false }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    release = json['release']
    patch("/requests/#{row['id']}", { version: 2, release_id: release['id'] }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    login
    get '/releases'
    expect(json['releases']).to eq([])
    get "/requests/#{row['id']}"
    expect(json['release']).to be_nil
    login('admin')
    put("/releases/#{release['id']}", { version: 1, published: true }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    login
    get "/releases/#{release['id']}"
    expect(json['requests'].length).to eq(1)
  end
  it 'validates uploads and exposes screenshots only with an accepted request' do
    bytes = "\x89PNG\r\n\x1a\n\0\0\0\rIHDR".b + 'x' * 20
    post('/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64(bytes)}" }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    url = json['image_url']
    post('/requests', { title: 'Screenshot', description: 'Context', image_url: url }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    row = json['request']
    login('other')
    get url
    expect(last_response.status).to eq(404)
    post('/requests', { title: 'Stolen', description: 'Context', image_url: url }.to_json)
    expect(last_response.status).to eq(422), last_response.body
    publish(row)
    delete('/sessions/current', {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get url
    expect(last_response.status).to eq(200)
  end
  it 'rejects community merges without changing either request' do
    a = publish(idea('Source'))
    b = publish(idea('Destination'))
    login('other')
    post('/merges', { source_id: a['id'], target_id: b['id'] }.to_json)
    expect(last_response.status).to eq(403)
    expect(db[:requests].where(merged_into: nil).count).to eq(2)
  end

  it 'preserves merged history and rejects votes or merges into a merged request' do
    a = publish(idea('Source'))
    b = publish(idea('Destination'))
    post('/merges', { source_id: a['id'], target_id: b['id'] }.to_json)
    expect(last_response.status).to eq(201)
    post('/votes', { request_id: a['id'] }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    post('/merges', { source_id: b['id'], target_id: a['id'] }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    delete("/requests/#{a['id']}", {}.to_json)
    expect(last_response.status).to eq(409), last_response.body
    expect(db[:requests].count).to eq(2)
  end

  it 'persists an author edit through legacy POST and returns it to moderation' do
    row = publish(idea)
    login
    post("/requests/#{row['id']}", { version: 2, title: 'Revised search' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:requests][id: row['id']]).to include(title: 'Revised search', version: 3, status: 'pending', description: 'Search across all our work.')
    expect(db[:history].where(request_id: row['id']).count).to eq(3)
  end

  it 'rolls back status and history changes when an edit links a missing release' do
    row = publish(idea)
    history = db[:history].all
    patch("/requests/#{row['id']}", { version: 2, status: 'shipped', release_id: 999_999 }.to_json)
    expect(last_response.status).to eq(422)
    expect(db[:requests][id: row['id']]).to include(status: 'under_review', version: 2, release_id: nil)
    expect(db[:history].all).to eq(history)
  end

  it 'persists false publication through PUT and hides the release from members' do
    login('admin')
    post('/releases', { title: 'Update', body: 'Details', date: Date.today.to_s, published: true }.to_json)
    expect(last_response.status).to eq(201)
    row = json['release']
    put("/releases/#{row['id']}", { version: 1, published: false }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:releases][id: row['id']]).to include(published: false, version: 2, title: 'Update', body: 'Details')
    login
    get("/releases/#{row['id']}")
    expect(last_response.status).to eq(404)
  end

  it 'persists comment edits through legacy POST and deletes with DELETE' do
    row = idea
    post('/comments', { request_id: row['id'], body: 'Original' }.to_json)
    expect(last_response.status).to eq(201)
    comment = json['comment']
    post("/comments/#{comment['id']}", { body: 'Revised' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:comments][id: comment['id']][:body]).to eq('Revised')
    delete("/comments/#{comment['id']}", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:comments].count).to eq(0)
  end

  it 'rejects a request page limit above one hundred' do
    get('/requests?limit=101')
    expect(last_response.status).to eq(400)
  end
end
