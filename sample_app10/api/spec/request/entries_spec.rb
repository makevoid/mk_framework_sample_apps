# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Buildlog publishing' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp10::ROOT, 'config.ru')) }
  let(:attributes) do
    { title: 'A careful API', slug: 'careful-api', summary: 'Small boundaries', body: "## Example\n\n```ruby\nputs 'hello'\n```", kind: 'article', status: 'draft', cover: 'hero',
      tags: ['Ruby', 'API'], featured: true }
  end
  before do
    Entry.dataset.delete
    DB[:tags].delete
    DB[:admin_sessions].delete
    AdminAuth.instance_variable_set(:@attempts, {})
    header 'CONTENT_TYPE', 'application/json'
  end
  def login
    post '/admin_sessions', { password: 'admin105827' }.to_json
    expect(last_response.status).to eq(200), last_response.body
  end

  def create_entry(attributes)
    post '/admin_entries', attributes.to_json
    expect(last_response.status).to eq(201), last_response.body
    JSON.parse(last_response.body).fetch('entry')
  end

  it 'protects editorial endpoints and rejects wrong passwords' do
    get '/admin_entries'
    expect(last_response.status).to eq(401)
    post '/admin_sessions', { password: 'wrong' }.to_json
    expect(last_response.status).to eq(401)
    post '/uploads', { data: 'bad' }.to_json
    expect(last_response.status).to eq(401)
    post '/entries', attributes.to_json
    expect(last_response.status).to eq(405)
  end

  it 'keeps drafts and their tags private, publishes and preserves slugs on title changes' do
    login
    entry = create_entry(attributes)
    get '/entries'
    expect(JSON.parse(last_response.body)['total']).to eq(0)
    get '/entries/careful-api'
    expect(last_response.status).to eq(404)
    get '/catalog'
    expect(JSON.parse(last_response.body)['tags']).to eq([])
    patch "/admin_entries/#{entry['id']}", { status: 'published', title: 'Renamed' }.to_json
    expect(last_response.status).to eq(200), last_response.body
    get '/entries/careful-api'
    expect(JSON.parse(last_response.body)['entry']).to include('title' => 'Renamed', 'tags' => %w[api ruby], 'reading_minutes' => 1)
    get '/entries?tag=ruby&q=Renamed&kind=article'
    expect(JSON.parse(last_response.body)['total']).to eq(1)
  end

  it 'supports projects, screenshots and related entries without leaking linked drafts' do
    login
    draft = create_entry(attributes)
    project = create_entry(attributes.merge(title: 'Orbit', slug: 'orbit', kind: 'project', status: 'published', images: [{ url: 'project-orbit', caption: 'Overview' }],
                                            related_ids: [draft['id']]))
    get '/entries/orbit'
    expect(JSON.parse(last_response.body)['entry']['related']).to eq([])
    get "/admin_entries/#{project['id']}"
    expect(JSON.parse(last_response.body)['entry']['related_ids']).to eq([draft['id']])
    put "/admin_entries/#{draft['id']}", { status: 'published' }.to_json
    get '/entries/orbit'
    expect(JSON.parse(last_response.body)['entry']['related'].first['slug']).to eq('careful-api')
    delete "/admin_entries/#{draft['id']}", '{}'
    expect(last_response.status).to eq(200)
    expect(DB[:entry_links].count).to eq(0)
  end

  it 'rolls back invalid updates and rejects duplicate slugs, bad links and unsafe URLs' do
    login
    entry = create_entry(attributes)
    patch "/admin_entries/#{entry['id']}", { title: '', tags: ['lost'] }.to_json
    expect(last_response.status).to eq(422), last_response.body
    expect(Entry[entry['id']].title).to eq('A careful API')
    post '/admin_entries', attributes.to_json
    expect(last_response.status).to eq(409)
    patch "/admin_entries/#{entry['id']}", { related_ids: [99_999] }.to_json
    expect(last_response.status).to eq(400)
    patch "/admin_entries/#{entry['id']}", { demo_url: 'javascript:alert(1)' }.to_json
    expect(last_response.status).to eq(422)
  end

  it 'paginates and rejects invalid bounds, filters series, and revokes logout' do
    login
    3.times { |i| create_entry(attributes.merge(slug: "article-#{i}", status: 'published', series: 'Series A')) }
    get '/entries?limit=2&offset=2&series=Series+A'
    expect(JSON.parse(last_response.body).values_at('total', 'offset')).to eq([3, 2])
    expect(JSON.parse(last_response.body)['entries'].length).to eq(1)
    get '/entries?limit=101'
    expect(last_response.status).to eq(400)
    cookie = rack_mock_session.cookie_jar['buildlog_admin_session']
    delete '/admin_sessions/current', '{}'
    set_cookie "buildlog_admin_session=#{cookie}"
    get '/admin_entries'
    expect(last_response.status).to eq(401)
  end

  it 'stores uploaded image bytes and rejects invalid formats' do
    login
    bytes = Base64.strict_decode64('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Wl6yUQAAAAASUVORK5CYII=')
    post '/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64(bytes)}" }.to_json
    expect(last_response.status).to eq(201), last_response.body
    url = JSON.parse(last_response.body)['image_url']
    get url
    expect(last_response.body.b).to eq(bytes)
    post '/uploads', { data: 'data:image/svg+xml;base64,PHN2Zz4=' }.to_json
    expect(last_response.status).to eq(400)
  end

  it 'persists a partial PUT and preserves omitted relationships and false' do
    login
    entry = create_entry(attributes)
    expect_any_instance_of(Entry).to receive(:save).once.and_call_original
    put("/admin_entries/#{entry['id']}", { title: 'Updated', featured: false, ignored: 'value' }.to_json)
    expect(last_response.status).to eq(200)
    expect(Entry[entry['id']].values).to include(title: 'Updated', featured: false, body: attributes[:body])
    get("/admin_entries/#{entry['id']}")
    expect(JSON.parse(last_response.body)['entry']).to include('tags' => %w[api ruby], 'slug' => 'careful-api')
  end

  it 'destroys an entry once and keeps the deletion envelope' do
    login
    entry = create_entry(attributes)
    expect_any_instance_of(Entry).to receive(:destroy).once.and_call_original
    delete("/admin_entries/#{entry['id']}", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(JSON.parse(last_response.body)).to eq('deleted' => true)
    expect(Entry[entry['id']]).to be_nil
    expect(DB[:entry_tags].count).to eq(0)
  end

  it 'keeps legacy POST updates disabled' do
    login
    entry = create_entry(attributes)
    post("/admin_entries/#{entry['id']}", { title: 'Unexpected' }.to_json)
    expect(last_response.status).to eq(405)
    expect(Entry[entry['id']].title).to eq(attributes[:title])
  end

  it 'keeps legacy POST deletion disabled' do
    login
    entry = create_entry(attributes)
    post("/admin_entries/#{entry['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(404)
    expect(Entry[entry['id']]).not_to be_nil
  end
end
