# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Sample 16 complete workflows' do
  def json = JSON.parse(last_response.body)

  def login(name='owner')
    post('/sessions', { email: "#{name}@test.test", password: password }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    json
  end

  def event
    post('/manage_events', { title: 'Test gathering', description: 'A welcoming event for people who enjoy learning.', venue: 'Test Hall', image_url: 'code',
                             tags: ['technology'], speakers: [{ name: 'Sam Test', bio: 'Local speaker and maker.' }] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['event']
  end

  def session(parent, capacity=1)
    post('/workshops', { event_id: parent['id'], title: 'Workshop', agenda: 'Build a small and useful thing.', starts_at: (Time.now.utc + 3600).iso8601,
                         ends_at: (Time.now.utc + 7200).iso8601, capacity: capacity, speaker_id: parent['speakers'][0]['id'] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['workshop']
  end

  def publish(parent)
    patch("/manage_events/#{parent['id']}", { version: parent['version'], status: 'published' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    json['event']
  end

  def register(row)
    post("/workshops/#{row['id']}/registrations", {}.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['registration']
  end

  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp16::ROOT, 'config.ru')) }
  let(:db) { DB }
  let(:auth) { Auth }
  let(:password) { 'example123456' }

  before do
    [:registrations, :workshops, :speakers, :events, :uploads, :sessions, :users].each { |table| db[table].delete }
    auth.instance_variable_set(:@attempts, {})
    encoded = auth.hash_password(password)
    %w[owner other third admin].each do |name|
      db[:users].insert(name: name, email: "#{name}@test.test", password_hash: encoded, role: name == 'admin' ? 'admin' : "organizer", created_at: Time.now.utc)
    end
    header 'CONTENT_TYPE', 'application/json'
    login
  end

  it 'uses private sessions, blocks privilege escalation and supports account creation and logout' do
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

  it 'keeps drafts private, validates publication and scopes organizer management' do
    parent = event
    get "/events/#{parent['id']}"
    expect(last_response.status).to eq(404)
    patch("/manage_events/#{parent['id']}", { version: 1, status: 'published' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    row = session(parent)
    publish(parent)
    get '/events', q: 'gathering', tag: 'technology'
    expect(json['total']).to eq(1)
    get '/events', q: '%'
    expect(json['total']).to eq(0)
    get '/events', limit: 1001
    expect(last_response.status).to eq(400)
    login('other')
    patch("/manage_events/#{parent['id']}", { version: 2, title: 'Steal' }.to_json)
    expect(last_response.status).to eq(403), last_response.body
    get '/attendees', event_id: parent['id']
    expect(last_response.status).to eq(403)
    patch("/workshops/#{row['id']}", { version: 1, capacity: 10 }.to_json)
    expect(last_response.status).to eq(403), last_response.body
  end

  it 'enforces capacity, duplicates and FIFO promotion on cancellation and rejoining' do
    parent = event
    row = session(parent)
    publish(parent)
    first = register(row)
    expect(first['status']).to eq('confirmed')
    post('/registrations', { workshop_id: row['id'] }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    login('other')
    second = register(row)
    expect(second.values_at('status', 'position')).to eq(['waitlisted', 1])
    login('third')
    third = register(row)
    expect(third['position']).to eq(2)
    login
    post("/registrations/#{first['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(db[:registrations][id: second['id']][:status]).to eq('confirmed')
    login('third')
    get '/registrations'
    expect(json['registrations'][0]['position']).to eq(1)
    login
    again = register(row)
    expect(again.values_at('status', 'position')).to eq(['waitlisted', 2])
  end

  it 'promotes when capacity increases and protects confirmed places and registered time slots' do
    parent = event
    row = session(parent)
    publish(parent)
    register(row)
    login('other')
    waiting = register(row)
    login
    put("/workshops/#{row['id']}", { version: 1, capacity: 2 }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(db[:registrations][id: waiting['id']][:status]).to eq('confirmed')
    patch("/workshops/#{row['id']}", { version: 2, capacity: 1 }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    post("/workshops/#{row['id']}", { version: 1, capacity: 3 }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    patch("/workshops/#{row['id']}", { version: 2, starts_at: (Time.now.utc + 4000).iso8601 }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    delete("/workshops/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(409), last_response.body
  end

  it 'checks confirmed attendees in, reports totals, and cancels all seats when an event is cancelled' do
    parent = event
    row = session(parent)
    published = publish(parent)
    seat = register(row)
    patch("/checkins/#{seat['id']}", { checked_in: true }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['registration']['checked_in_at']).not_to be_nil
    delete("/registrations/#{seat['id']}", {}.to_json)
    expect(last_response.status).to eq(409), last_response.body
    get '/attendees', event_id: parent['id']
    expect(json['report']).to eq({ 'confirmed' => 1, 'waitlisted' => 0, 'checked_in' => 1 })
    put("/checkins/#{seat['id']}", { checked_in: false }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    patch("/manage_events/#{parent['id']}", { version: published['version'], status: 'cancelled' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(db[:registrations][id: seat['id']][:status]).to eq('cancelled')
    post('/registrations', { workshop_id: row['id'] }.to_json)
    expect(last_response.status).to eq(404), last_response.body
    patch("/manage_events/#{parent['id']}", { version: 3, status: 'published' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
  end

  it 'keeps calendar files valid, folds unicode lines and hides draft sessions' do
    parent = event
    row = session(parent)
    get "/calendar/#{row['id']}.ics"
    expect(last_response.status).to eq(404)
    publish(parent)
    db[:workshops].where(id: row['id']).update(title: "#{'é' * 80}, demo;\nline")
    get "/calendar/#{row['id']}.ics"
    expect(last_response.status).to eq(200)
    expect(last_response.content_type).to include('text/calendar')
    expect(last_response.body).to include('BEGIN:VCALENDAR', "DTSTART:", '\\, demo\\;\\nline')
    expect(last_response.body.split("\r\n").all? { |line| line.bytesize <= 75 && line.valid_encoding? }).to eq(true)
  end

  it 'rolls nested speaker edits back and rejects cross-event speakers' do
    parent = event
    row = session(parent)
    other = event
    patch("/manage_events/#{parent['id']}", { version: 1, title: 'Changed', speakers: [] }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    expect(db[:events][id: parent['id']][:title]).to eq('Test gathering')
    patch("/workshops/#{row['id']}", { version: 1, speaker_id: other['speakers'][0]['id'] }.to_json)
    expect(last_response.status).to eq(422), last_response.body
    patch("/workshops/#{row['id']}", { version: 1, capacity: 0 }.to_json)
    expect(last_response.status).to eq(422), last_response.body
    patch("/workshops/#{row['id']}", { version: 1, ends_at: 'not-a-time' }.to_json)
    expect(last_response.status).to eq(422), last_response.body
  end

  it 'rejects past registration and check-in outside the session window' do
    parent = event
    row = session(parent)
    publish(parent)
    seat = register(row)
    db[:workshops].where(id: row['id']).update(starts_at: Time.now.utc + 172_800, ends_at: Time.now.utc + 180_000)
    patch("/checkins/#{seat['id']}", { checked_in: true }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    db[:workshops].where(id: row['id']).update(starts_at: Time.now.utc - 7200, ends_at: Time.now.utc - 3600)
    login('other')
    post('/registrations', { workshop_id: row['id'] }.to_json)
    expect(last_response.status).to eq(409), last_response.body
  end

  it 'serializes simultaneous requests for the last seat without overbooking' do
    parent = event
    row = session(parent)
    publish(parent)
    cookies = %w[other third].map do |name|
      token = SecureRandom.hex(32)
      user = db[:users][email: "#{name}@test.test"]
      db[:sessions].insert(token_digest: auth.digest(token), user_id: user[:id], expires_at: Time.now.utc + 3600)
      "#{auth::COOKIE}=#{token}"
    end
    rack_app = app
    gate = Queue.new
    threads = cookies.map do |cookie|
      Thread.new do
        gate.pop
        client = Rack::Test::Session.new(rack_app)
        client.set_cookie(cookie)
        client.post("/workshops/#{row['id']}/registrations", '{}', 'CONTENT_TYPE' => 'application/json')
      end
    end
    2.times { gate << true }
    responses = threads.map(&:value)
    expect(responses.map(&:status)).to eq([201, 201])
    expect(responses.map { |response| JSON.parse(response.body).dig('registration', 'status') }.sort).to eq(%w[confirmed waitlisted])
    expect(db[:registrations].where(workshop_id: row['id'], status: 'confirmed').count).to eq(1)
  end

  it 'keeps registration history and cancellation scoped to the signed-in account' do
    parent = event
    row = session(parent)
    publish(parent)
    first = register(row)
    login('other')
    own = register(row)
    get '/registrations'
    expect(json['registrations'].map { |item| item['id'] }).to eq([own['id']])
    delete("/registrations/#{first['id']}", {}.to_json)
    expect(last_response.status).to eq(404)
    expect(db[:registrations][id: first['id']][:status]).to eq('confirmed')
  end

  it 'persists a partial PUT event edit without replacing omitted speakers' do
    parent = event
    put("/manage_events/#{parent['id']}", { version: 1, title: 'Updated gathering' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:events][id: parent['id']]).to include(title: 'Updated gathering', venue: 'Test Hall', version: 2)
    get("/manage_events/#{parent['id']}")
    expect(json['event']['speakers']).to eq(parent['speakers'])
    expect(json['event']['tags']).to eq(['technology'])
  end

  it 'persists an event edit through legacy POST with one version increment' do
    parent = event
    post("/manage_events/#{parent['id']}", { version: 1, title: 'Legacy gathering' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:events][id: parent['id']]).to include(title: 'Legacy gathering', version: 2)
  end

  it 'persists null speakers through PUT without accepting a replacement event' do
    parent = event
    row = session(parent)
    other = event
    put("/workshops/#{row['id']}", { version: 1, speaker_id: nil, event_id: other['id'] }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:workshops][id: row['id']]).to include(event_id: parent['id'], speaker_id: nil, capacity: 1, version: 2)
  end

  it 'scopes registration creation through the URL despite a conflicting body identifier' do
    parent = event
    row = session(parent)
    publish(parent)
    post("/workshops/#{row['id']}/registrations", { workshop_id: 99_999 }.to_json)
    expect(last_response.status).to eq(201)
    expect(db[:registrations].first[:workshop_id]).to eq(row['id'])
    expect(json['registration']['status']).to eq('confirmed')
  end

  it 'rejects a missing URL workshop even when the body names a valid workshop' do
    parent = event
    row = session(parent)
    publish(parent)
    post('/workshops/99999/registrations', { workshop_id: row['id'] }.to_json)
    expect(last_response.status).to eq(404)
    expect(db[:registrations].count).to eq(0)
  end

  it 'clears check-in through PUT when checked_in is false' do
    parent = event
    row = session(parent)
    publish(parent)
    seat = register(row)
    patch("/checkins/#{seat['id']}", { checked_in: true }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:registrations][id: seat['id']][:checked_in_at]).not_to be_nil
    put("/checkins/#{seat['id']}", { checked_in: false }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:registrations][id: seat['id']][:checked_in_at]).to be_nil
    expect(json['registration']['checked_in_at']).to be_nil
  end

  it 'deletes an unused draft workshop through DELETE' do
    row = session(event)
    delete("/workshops/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(json).to eq('deleted' => true)
    expect(db[:workshops][id: row['id']]).to be_nil
  end

  it 'deletes an unused draft workshop through legacy POST' do
    row = session(event)
    post("/workshops/#{row['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(json).to eq('deleted' => true)
    expect(db[:workshops][id: row['id']]).to be_nil
  end
end
