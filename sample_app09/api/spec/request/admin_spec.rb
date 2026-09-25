# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Private reservation backoffice' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp9::ROOT, 'config.ru')) }
  let(:vehicle_attributes) { JSON.parse(File.read(File.join(SampleApp9::ROOT, 'db/seeds.json'))).first }
  before do
    DB[:admin_sessions].delete
    Reservation.dataset.delete
    Vehicle.dataset.delete
    AdminAuth.instance_variable_set(:@attempts, {})
    header 'CONTENT_TYPE', 'application/json'
  end

  def reserve(name, vehicle_name)
    car = Vehicle.create(vehicle_attributes.merge('name' => vehicle_name))
    post '/reservations', { vehicle_id: car.id, name: name, email: 'owner@example.test', phone: '+41 79 123 45 67' }.to_json
    expect(last_response.status).to eq(201)
    JSON.parse(last_response.body).fetch('reservation')
  end

  it 'requires authentication and rejects incorrect passwords and non-JSON login' do
    get '/admin_reservations'
    expect(last_response.status).to eq(401)
    expect(last_response.headers['cache-control']).to eq('no-store')
    post('/admin_sessions', { password: 'incorrect' }.to_json)
    expect(last_response.status).to eq(401)
    expect(DB[:admin_sessions].count).to eq(0)
    header 'CONTENT_TYPE', 'application/x-www-form-urlencoded'
    post '/admin_sessions', password: AdminAuth::DEMO_PASSWORD
    expect(last_response.status).to eq(400)
  end

  it 'lists private details and paginates newest first' do
    first = reserve('Alex Example', 'Aster Sedan')
    second = reserve('Robin Sample', 'Nara Coupe')
    post('/admin_sessions', { password: AdminAuth::DEMO_PASSWORD }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(last_response.headers['set-cookie']).to include('httponly', 'samesite=strict', 'max-age=28800')
    get '/admin_reservations?limit=1'
    expect(last_response.status).to eq(200), last_response.body
    payload = JSON.parse(last_response.body)
    expect(payload.values_at('total', 'total_reservations', 'available_vehicles')).to eq([2, 2, 0])
    expect(payload['reservations'].first).to include('reference' => second['reference'], 'name' => 'Robin Sample', 'email' => 'owner@example.test', 'vehicle_name' => 'Nara Coupe')
    get '/admin_reservations?limit=1&offset=1'
    expect(JSON.parse(last_response.body)['reservations'].first['reference']).to eq(first['reference'])
  end

  it 'revokes sessions on logout and refuses the old cookie' do
    post('/admin_sessions', { password: AdminAuth::DEMO_PASSWORD }.to_json)
    old_cookie = rack_mock_session.cookie_jar['volte_admin_session']
    delete '/admin_sessions/current', '{}'
    expect(last_response.status).to eq(200), last_response.body
    expect(DB[:admin_sessions].count).to eq(0)
    set_cookie "volte_admin_session=#{old_cookie}"
    get '/admin_reservations'
    expect(last_response.status).to eq(401)
  end

  it 'expires sessions and rejects forged cookies' do
    post('/admin_sessions', { password: AdminAuth::DEMO_PASSWORD }.to_json)
    DB[:admin_sessions].update(expires_at: Time.now.utc - 1)
    get '/admin_reservations'
    expect(last_response.status).to eq(401)
    set_cookie 'volte_admin_session=forged'
    get '/admin_reservations'
    expect(last_response.status).to eq(401)
  end

  it 'uses a password override and secure cookies over HTTPS' do
    original = ENV['VOLTE_ADMIN_PASSWORD']
    begin
      ENV['VOLTE_ADMIN_PASSWORD'] = 'another-demo-password'
      post('/admin_sessions', { password: AdminAuth::DEMO_PASSWORD }.to_json)
      expect(last_response.status).to eq(401)
      post 'https://example.org/admin_sessions', { password: 'another-demo-password' }.to_json
      expect(last_response.status).to eq(200), last_response.body
      expect(last_response.headers['set-cookie']).to include('secure')
    ensure
      ENV['VOLTE_ADMIN_PASSWORD'] = original
    end
  end

  it 'throttles repeated password attempts' do
    10.times { post('/admin_sessions', { password: 'wrong' }.to_json) }
    post('/admin_sessions', { password: 'wrong' }.to_json)
    expect(last_response.status).to eq(429)
    expect(last_response.headers['retry-after']).to eq('60')
  end

  it 'searches all reservations by customer name' do
    reserve('Alex Example', 'Aster Sedan')
    reserve('Robin Sample', 'Nara Coupe')
    post('/admin_sessions', { password: AdminAuth::DEMO_PASSWORD }.to_json)
    get '/admin_reservations?q=alex'
    expect(last_response.status).to eq(200), last_response.body
    expect(JSON.parse(last_response.body)['total']).to eq(1)
  end

  it 'searches all reservations by vehicle name' do
    reserve('Alex Example', 'Aster Sedan')
    reserve('Robin Sample', 'Nara Coupe')
    post('/admin_sessions', { password: AdminAuth::DEMO_PASSWORD }.to_json)
    get '/admin_reservations?q=Nara'
    expect(last_response.status).to eq(200), last_response.body
    expect(JSON.parse(last_response.body)['total']).to eq(1)
  end

  it 'searches all reservations by literal percent' do
    reserve('Alex Example', 'Aster Sedan')
    reserve('Robin Sample', 'Nara Coupe')
    post('/admin_sessions', { password: AdminAuth::DEMO_PASSWORD }.to_json)
    get '/admin_reservations?q=%25'
    expect(last_response.status).to eq(200), last_response.body
    expect(JSON.parse(last_response.body)['total']).to eq(0)
  end

  it 'rejects excessive backoffice page limits' do
    post('/admin_sessions', { password: AdminAuth::DEMO_PASSWORD }.to_json)
    get '/admin_reservations?limit=101'
    expect(last_response.status).to eq(400)
  end

  it 'keeps private details out of public inventory even for an administrator' do
    reserve('Robin Sample', 'Nara Coupe')
    post('/admin_sessions', { password: AdminAuth::DEMO_PASSWORD }.to_json)
    get '/vehicles'
    expect(last_response.body).not_to include('owner@example.test', 'Robin Sample')
    get '/reservations'
    expect(last_response.status).to eq(405)
  end
end
