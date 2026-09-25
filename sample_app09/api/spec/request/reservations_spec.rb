# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Electric vehicle reservations' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp9::ROOT, 'config.ru')) }
  let(:vehicle) do
    Vehicle.create({ 'name' => 'Aster S', 'description' => 'Fictional electric luxury sport sedan', 'body_style' => 'sedan', 'year' => 2024,
                     'mileage_km' => 12_000, 'price_cents' => 4_890_000, 'battery_kwh' => 82.0, 'range_km' => 510, 'dc_charge_kw' => 220,
                     'ac_charge_kw' => 11.0, 'charge_minutes' => 25, 'battery_health' => 97, 'condition' => 'Excellent', 'image_url' => 'sedan-pearl' })
  end

  let(:attributes) { { vehicle_id: vehicle.id, name: 'Alex Taylor', email: 'alex@example.test', phone: '+41 79 123 45 67' } }
  before do
    Reservation.dataset.delete
    Vehicle.dataset.delete
    header 'CONTENT_TYPE', 'application/json'
  end

  it 'atomically reserves a vehicle without returning contact data to inventory readers' do
    post '/reservations', attributes.to_json
    expect(last_response.status).to eq(201), last_response.body
    payload = JSON.parse(last_response.body).fetch('reservation')
    expect(payload.keys).to contain_exactly('reference', 'vehicle_id', 'created_at')
    expect(payload['reference']).to match(/\A[A-F0-9]{16}\z/)
    expect(Reservation.first.email).to eq('alex@example.test')
    expect(vehicle.refresh.availability).to eq('reserved')
    get '/vehicles'
    expect(last_response.body).not_to include('alex@example.test', '+41', 'Alex Taylor')
    get '/reservations'
    expect(last_response.status).to eq(405)
  end

  it 'rejects a second booking and keeps the first booking intact' do
    post '/reservations', attributes.to_json
    post '/reservations', attributes.merge(email: 'other@example.test').to_json
    expect(last_response.status).to eq(409)
    expect(Reservation.count).to eq(1)
    expect(Reservation.first.email).to eq('alex@example.test')
    delete "/vehicles/#{vehicle.id}"
    expect(last_response.status).to eq(409)
  end

  it 'rolls back a blank name and permits a later valid reservation' do
    post '/reservations', attributes.merge(name: ' ').to_json
    expect(last_response.status).to eq(422), last_response.body
    expect(vehicle.refresh.availability).to eq('available')
    expect(Reservation.count).to eq(0)
    post '/reservations', attributes.to_json
    expect(last_response.status).to eq(201)
  end

  it 'rolls back a invalid email and permits a later valid reservation' do
    post '/reservations', attributes.merge(email: 'invalid').to_json
    expect(last_response.status).to eq(422), last_response.body
    expect(vehicle.refresh.availability).to eq('available')
    expect(Reservation.count).to eq(0)
    post '/reservations', attributes.to_json
    expect(last_response.status).to eq(201)
  end

  it 'rolls back a short phone and permits a later valid reservation' do
    post '/reservations', attributes.merge(phone: '123').to_json
    expect(last_response.status).to eq(422), last_response.body
    expect(vehicle.refresh.availability).to eq('available')
    expect(Reservation.count).to eq(0)
    post '/reservations', attributes.to_json
    expect(last_response.status).to eq(201)
  end

  it 'rolls back a nonnumeric phone and permits a later valid reservation' do
    post '/reservations', attributes.merge(phone: 'abcdefghi').to_json
    expect(last_response.status).to eq(422), last_response.body
    expect(vehicle.refresh.availability).to eq('available')
    expect(Reservation.count).to eq(0)
    post '/reservations', attributes.to_json
    expect(last_response.status).to eq(201)
  end

  it 'rolls back a long email and permits a later valid reservation' do
    post '/reservations', attributes.merge(email: "#{'a' * 260}@example.test").to_json
    expect(last_response.status).to eq(422), last_response.body
    expect(vehicle.refresh.availability).to eq('available')
    expect(Reservation.count).to eq(0)
    post '/reservations', attributes.to_json
    expect(last_response.status).to eq(201)
  end

  it 'rejects missing vehicle without inserting a reservation' do
    post '/reservations', attributes.merge(vehicle_id: 999).to_json
    expect(last_response.status).to eq(404)
    expect(Reservation.count).to eq(0)
    expect(vehicle.refresh.availability).to eq('available')
  end

  it 'rejects string vehicle ID without inserting a reservation' do
    post '/reservations', attributes.merge(vehicle_id: '1').to_json
    expect(last_response.status).to eq(400)
    expect(Reservation.count).to eq(0)
    expect(vehicle.refresh.availability).to eq('available')
  end

  it 'rejects malformed JSON without inserting a reservation' do
    post '/reservations', '{'
    expect(last_response.status).to eq(400)
    expect(Reservation.count).to eq(0)
    expect(vehicle.refresh.availability).to eq('available')
  end

  it 'does not allow clients to overwrite availability through inventory updates' do
    patch "/vehicles/#{vehicle.id}", { availability: 'reserved', battery_health: 120 }.to_json
    expect(last_response.status).to eq(422)
    expect(vehicle.refresh.availability).to eq('available')
    get '/vehicles?body_style=hovercraft'
    expect(last_response.status).to eq(400)
  end

  it 'ignores availability on an otherwise valid inventory update' do
    patch("/vehicles/#{vehicle.id}", { availability: 'reserved', name: 'Updated' }.to_json)
    expect(last_response.status).to eq(200)
    expect(vehicle.refresh.values).to include(name: 'Updated', availability: 'available')
  end

  it 'saves the reservation and availability exactly once each' do
    vehicle
    expect_any_instance_of(Reservation).to receive(:save).once.and_call_original
    expect_any_instance_of(Vehicle).to receive(:save).once.and_call_original
    post('/reservations', attributes.to_json)
    expect(last_response.status).to eq(201)
    expect(Reservation.count).to eq(1)
    expect(vehicle.refresh.availability).to eq('reserved')
  end
end
