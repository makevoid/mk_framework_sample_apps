# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Vehicle CRUD' do
  include Rack::Test::Methods

  before { header 'CONTENT_TYPE', 'application/json' }

  def create_record
    post('/vehicles', attributes.to_json)
    expect(last_response.status).to eq(201)
    JSON.parse(last_response.body).fetch('vehicle')
  end

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp9::ROOT, 'config.ru')) }
  let(:attributes) do
    { 'name' => 'Aster S', 'description' => 'Fictional electric luxury sport sedan', 'body_style' => 'sedan', 'year' => 2024, 'mileage_km' => 12_000, 'price_cents' => 4_890_000,
      'battery_kwh' => 82.0, 'range_km' => 510, 'dc_charge_kw' => 220, 'ac_charge_kw' => 11.0, 'charge_minutes' => 25, 'battery_health' => 97,
      'condition' => 'Excellent', 'image_url' => 'sedan-pearl' }
  end

  before do
    Reservation.dataset.delete
    Vehicle.dataset.delete
  end

  it 'persists permitted fields and returns a 201 response through the Rack entrypoint' do
    response = post('/vehicles', JSON.generate(attributes.merge('id' => 999)), 'CONTENT_TYPE' => 'application/json')

    expect(response.status).to eq(201)
    record = Vehicle.first
    expect(record).not_to be_nil
    expect(record.id).not_to eq(999)
    payload = JSON.parse(response.body).fetch('vehicle')
    expect(payload.fetch('id')).to eq(record.id)
    expect(payload.keys).to match_array(%w[id name description body_style year mileage_km price_cents battery_kwh range_km dc_charge_kw ac_charge_kw charge_minutes battery_health
                                           condition image_url availability created_at updated_at])
  end

  it 'rejects missing required fields without inserting a record' do
    response = post('/vehicles', '{}', 'CONTENT_TYPE' => 'application/json')

    expect(response.status).to eq(422)
    expect(Vehicle.count).to eq(0)
  end

  it 'rejects an invalid field type without inserting a record' do
    attributes['name'] = []
    response = post('/vehicles', JSON.generate(attributes), 'CONTENT_TYPE' => 'application/json')

    expect(response.status).to eq(400)
    expect(Vehicle.count).to eq(0)
  end

  it 'lists records in ID order, including an empty collection' do
    expect(JSON.parse(get('/vehicles').body)).to eq('vehicles' => [])
    records = [create_record, create_record]
    response = get('/vehicles')
    expect(response.status).to eq(200)
    expect(JSON.parse(response.body).fetch('vehicles')).to eq(records)
  end

  it 'shows a single record' do
    record = create_record
    response = get("/vehicles/#{record.fetch('id')}")
    expect(response.status).to eq(200)
    expect(JSON.parse(response.body).fetch('vehicle')).to eq(record)
  end

  it 'updates permitted fields with PATCH, preserving omitted fields and the ID' do
    record = create_record
    changes = { 'name' => 'Updated', 'id' => 999 }
    response = patch("/vehicles/#{record.fetch('id')}", changes.to_json)
    expect(response.status).to eq(200)
    payload = JSON.parse(response.body).fetch('vehicle')
    expect(payload.fetch('id')).to eq(record.fetch('id'))
    expect(payload.fetch('name')).to eq('Updated')
    expect(payload.except('name', 'updated_at')).to eq(record.except('name', 'updated_at'))
    get("/vehicles/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('vehicle')).to eq(payload)
    expect(Vehicle.count).to eq(1)
  end

  it 'updates permitted fields with PUT, preserving omitted fields and the ID' do
    record = create_record
    changes = { 'name' => 'Updated', 'id' => 999 }
    response = put("/vehicles/#{record.fetch('id')}", changes.to_json)
    expect(response.status).to eq(200)
    payload = JSON.parse(response.body).fetch('vehicle')
    expect(payload.fetch('id')).to eq(record.fetch('id'))
    expect(payload.fetch('name')).to eq('Updated')
    expect(payload.except('name', 'updated_at')).to eq(record.except('name', 'updated_at'))
    get("/vehicles/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('vehicle')).to eq(payload)
    expect(Vehicle.count).to eq(1)
  end

  it 'rejects a array name update without changing stored data' do
    record = create_record
    patch("/vehicles/#{record.fetch('id')}", { name: [] }.to_json)
    expect(last_response.status).to eq(400)
    get("/vehicles/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('vehicle')).to eq(record)
  end

  it 'rejects a null name update without changing stored data' do
    record = create_record
    patch("/vehicles/#{record.fetch('id')}", { name: nil }.to_json)
    expect(last_response.status).to eq(400)
    get("/vehicles/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('vehicle')).to eq(record)
  end

  it 'rejects a blank name update without changing stored data' do
    record = create_record
    patch("/vehicles/#{record.fetch('id')}", { name: '' }.to_json)
    expect(last_response.status).to eq(422)
    get("/vehicles/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('vehicle')).to eq(record)
  end

  it 'deletes a record and returns its public attributes' do
    record = create_record
    response = delete("/vehicles/#{record.fetch('id')}")
    expect(response.status).to eq(200)
    expect(JSON.parse(response.body).fetch('vehicle')).to eq(record)
    expect(Vehicle.count).to eq(0)
    expect(get("/vehicles/#{record.fetch('id')}").status).to eq(404)
  end

  it 'returns 404 for GET of a missing record' do
    get('/vehicles/999999')
    expect(last_response.status).to eq(404)
    expect(Vehicle.count).to eq(0)
  end

  it 'returns 404 for PATCH of a missing record' do
    patch('/vehicles/999999', attributes.to_json)
    expect(last_response.status).to eq(404)
    expect(Vehicle.count).to eq(0)
  end

  it 'returns 404 for PUT of a missing record' do
    put('/vehicles/999999', attributes.to_json)
    expect(last_response.status).to eq(404)
    expect(Vehicle.count).to eq(0)
  end

  it 'returns 404 for DELETE of a missing record' do
    delete('/vehicles/999999')
    expect(last_response.status).to eq(404)
    expect(Vehicle.count).to eq(0)
  end

  it 'rejects the disabled legacy POST update without changing data' do
    record = create_record
    post("/vehicles/#{record.fetch('id')}", { name: 'Changed' }.to_json)
    expect(last_response.status).to eq(405)
    get("/vehicles/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('vehicle')).to eq(record)
  end

  it 'rejects zero limit' do
    get '/vehicles', limit: 0
    expect(last_response.status).to eq(400)
  end

  it 'rejects excessive limit' do
    get '/vehicles', limit: 101
    expect(last_response.status).to eq(400)
  end

  it 'rejects negative offset' do
    get '/vehicles', offset: -1
    expect(last_response.status).to eq(400)
  end

  it 'rejects excessive offset' do
    get '/vehicles', offset: 10_001
    expect(last_response.status).to eq(400)
  end

  it 'filters body style and availability before ordered pagination' do
    Vehicle.create(attributes.merge('body_style' => 'coupe'))
    Vehicle.create(attributes.merge('availability' => 'reserved'))
    Vehicle.create(attributes.merge('name' => 'First'))
    second = Vehicle.create(attributes.merge('name' => 'Second'))
    get '/vehicles', body_style: 'sedan', availability: 'available', limit: 1, offset: 1
    expect(last_response.status).to eq(200)
    records = JSON.parse(last_response.body).fetch('vehicles')
    expect(records.map { |record| record.fetch('id') }).to eq([second.id])
  end

  it 'rejects unknown availability filters' do
    get '/vehicles', availability: 'sold'
    expect(last_response.status).to eq(400)
  end
end
