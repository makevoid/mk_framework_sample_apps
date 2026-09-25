# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Rolecraft board and private workflows' do
  def account(email, role='candidate')
    post '/accounts', { name: 'Example Person', email: email, password: password, role: role, company_name: 'Example Company' }.to_json
    expect(last_response.status).to eq(201), last_response.body
    JSON.parse(last_response.body)['user']
  end

  def login(email)
    post '/sessions', { email: email, password: password }.to_json
    expect(last_response.status).to eq(200), last_response.body
  end

  def create_job
    post '/manage_jobs', attributes.to_json
    expect(last_response.status).to eq(201), last_response.body
    JSON.parse(last_response.body)['job']
  end

  def admin
    id = DB[:users].insert(name: 'Admin', email: 'admin@test.test', role: 'admin', password_hash: Auth.hash_password(password), created_at: Time.now.utc)
    login('admin@test.test')
    id
  end

  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp11::ROOT, 'config.ru')) }
  let(:password) { 'example112233' }
  let(:attributes) do
    { title: 'Ruby engineer', description: 'Build thoughtful software with a small team.', role: 'backend', seniority: 'senior', location: 'Zurich', remote_policy: 'remote',
      employment_type: 'full-time', salary_min: 100_000, salary_max: 130_000, currency: 'CHF', status: 'pending', required_skills: %w[ruby sql],
      preferred_skills: %w[docker], expires_at: (Date.today + 30).iso8601 }
  end
  before do
    db = DB
    [:applications, :saved_jobs, :job_skills, :jobs, :skills, :sessions, :companies, :users].each { |table| db[table].delete }
    Auth.instance_variable_set(:@attempts, {})
    header 'CONTENT_TYPE', 'application/json'
  end

  it 'registers local accounts, rejects admin escalation and revokes sessions' do
    user = account('candidate@test.test')
    expect(user['role']).to eq('candidate')
    expect(DB[:users][id: user['id']][:password_hash]).not_to include(password)
    cookie = rack_mock_session.cookie_jar['rolecraft_session']
    delete '/sessions/current', '{}'
    set_cookie "rolecraft_session=#{cookie}"
    get '/applications'
    expect(last_response.status).to eq(401)
    post '/accounts', { name: 'Admin', email: 'hack@test.test', password: password, role: 'admin' }.to_json
    expect(last_response.status).to eq(400)
    post '/sessions', { email: 'candidate@test.test', password: 'wrong' }.to_json
    expect(last_response.status).to eq(401)
  end

  it 'requires moderation and scopes employer jobs to their company' do
    owner = account('owner@test.test', 'employer')
    job = create_job
    get '/jobs'
    expect(JSON.parse(last_response.body)['total']).to eq(0)
    patch "/manage_jobs/#{job['id']}", { status: 'published' }.to_json
    expect(last_response.status).to eq(403)
    other = account('other@test.test', 'employer')
    patch "/manage_jobs/#{job['id']}", { title: 'Stolen' }.to_json
    expect(last_response.status).to eq(404)
    patch "/manage_companies/#{owner['company']['id']}", { name: 'Stolen' }.to_json
    expect(last_response.status).to eq(404)
    admin
    patch "/manage_jobs/#{job['id']}", { status: 'published', review_note: 'Approved' }.to_json
    expect(last_response.status).to eq(200), last_response.body
    get "/jobs/#{job['id']}"
    expect(last_response.status).to eq(200)
    expect(last_response.body).not_to include('review_note', 'password_hash', 'owner@test.test')
    login('owner@test.test')
    patch "/manage_jobs/#{job['id']}", { title: 'Edited after approval', company_id: other['company']['id'] }.to_json
    expect(JSON.parse(last_response.body)['job']).to include('status' => 'pending', 'company_id' => owner['company']['id'])
  end

  it 'filters roles and skills, applies salary in a selected currency and hides expiry' do
    account('owner@test.test', 'employer')
    job = create_job
    Job[job['id']].update(status: 'published')
    get '/jobs?role=backend&remote_policy=remote&skills=go,ruby&currency=CHF&min_salary=90000&limit=1'
    expect(last_response.status).to eq(200), last_response.body
    expect(JSON.parse(last_response.body)['total']).to eq(1)
    get '/jobs?skills=python'
    expect(JSON.parse(last_response.body)['total']).to eq(0)
    get '/jobs?min_salary=90000'
    expect(last_response.status).to eq(400)
    get '/jobs?limit=101'
    expect(last_response.status).to eq(400)
    Job[job['id']].update(expires_at: Date.today - 1)
    get '/jobs'
    expect(JSON.parse(last_response.body)['total']).to eq(0)
    get "/jobs/#{job['id']}"
    expect(last_response.status).to eq(404)
  end

  it 'keeps applications private, rejects duplicates and scopes application review' do
    account('owner@test.test', 'employer')
    job = create_job
    Job[job['id']].update(status: 'published')
    account('candidate@test.test')
    payload = { job_id: job['id'], introduction: 'I enjoy building reliable Ruby applications.', portfolio_url: 'https://example.test/portfolio' }
    post '/applications', payload.to_json
    expect(last_response.status).to eq(201), last_response.body
    application = JSON.parse(last_response.body)['application']
    post '/applications', payload.to_json
    expect(last_response.status).to eq(409)
    account('stranger@test.test')
    get '/applications'
    expect(JSON.parse(last_response.body)['total']).to eq(0)
    patch "/applications/#{application['id']}", { status: 'shortlisted' }.to_json
    expect(last_response.status).to eq(403)
    account('other@test.test', 'employer')
    get '/applications'
    expect(JSON.parse(last_response.body)['total']).to eq(0)
    patch "/applications/#{application['id']}", { status: 'shortlisted' }.to_json
    expect(last_response.status).to eq(404)
    login('owner@test.test')
    get '/applications'
    expect(JSON.parse(last_response.body)['applications'].first['candidate']['email']).to eq('candidate@test.test')
    patch "/applications/#{application['id']}", { status: 'reviewing' }.to_json
    expect(last_response.status).to eq(200)
  end

  it 'persists candidate shortlists, prevents duplicates and permits only owned removal' do
    account('owner@test.test', 'employer')
    job = create_job
    Job[job['id']].update(status: 'published')
    account('candidate@test.test')
    post('/saved_jobs', { job_id: job['id'] }.to_json)
    expect(last_response.status).to eq(200)
    post('/saved_jobs', { job_id: job['id'] }.to_json)
    expect(last_response.status).to eq(200)
    expect(DB[:saved_jobs].count).to eq(1)
    account('other@test.test')
    delete "/saved_jobs/#{job['id']}", '{}'
    expect(DB[:saved_jobs].count).to eq(1)
    login('candidate@test.test')
    get '/saved_jobs'
    expect(JSON.parse(last_response.body)['total']).to eq(1)
    Job[job['id']].update(status: 'pending', title: 'Unapproved edit')
    get '/saved_jobs'
    expect(JSON.parse(last_response.body)['total']).to eq(0)
    expect(last_response.body).not_to include('Unapproved edit')
    delete "/saved_jobs/#{job['id']}", '{}'
    expect(DB[:saved_jobs].count).to eq(0)
  end

  it 'validates salary, dates, safe company URLs and atomic skill updates' do
    user = account('owner@test.test', 'employer')
    job = create_job
    put "/manage_jobs/#{job['id']}", { salary_min: 200_000, required_skills: ['lost'] }.to_json
    expect(last_response.status).to eq(422), last_response.body
    get "/manage_jobs/#{job['id']}"
    expect(JSON.parse(last_response.body)['job']['required_skills']).to eq(%w[ruby sql])
    patch "/manage_jobs/#{job['id']}", { expires_at: 'not-a-date' }.to_json
    expect(last_response.status).to eq(422)
    patch "/manage_companies/#{user['company']['id']}", { website: 'javascript:alert(1)' }.to_json
    expect(last_response.status).to eq(422)
    header 'CONTENT_TYPE', 'application/x-www-form-urlencoded'
    post '/sessions', { email: 'owner@test.test', password: password }
    expect(last_response.status).to eq(400)
  end

  it 'persists a partial PUT with one save and retains salary and skills' do
    account('owner@test.test', 'employer')
    job = create_job
    expect_any_instance_of(Job).to receive(:save).once.and_call_original
    put("/manage_jobs/#{job['id']}", { title: 'Updated Ruby role', ignored: 'value' }.to_json)
    expect(last_response.status).to eq(200)
    expect(Job[job['id']].values).to include(title: 'Updated Ruby role', salary_min: 100_000, salary_max: 130_000)
    get("/manage_jobs/#{job['id']}")
    expect(JSON.parse(last_response.body)['job']['required_skills']).to eq(%w[ruby sql])
  end

  it 'keeps legacy POST updates disabled' do
    account('owner@test.test', 'employer')
    job = create_job
    post("/manage_jobs/#{job['id']}", { title: 'Unexpected' }.to_json)
    expect(last_response.status).to eq(405)
    expect(Job[job['id']].title).to eq(attributes[:title])
  end
end
