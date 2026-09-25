# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Product CRUD' do
  include Rack::Test::Methods

  before { header 'CONTENT_TYPE', 'application/json' }

  def create_record
    post('/products', attributes.to_json)
    expect(last_response.status).to eq(201)
    JSON.parse(last_response.body).fetch('product')
  end

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp8::ROOT, 'config.ru')) }
  let(:attributes) { { 'name' => 'Ceramic cup', 'description' => 'Handmade stoneware', 'price_cents' => 2800, 'image_url' => 'catalog-cup', 'category' => 'Home', 'stock' => 12 } }

  before { Product.dataset.delete }

  it 'persists permitted fields and returns a 201 response through the Rack entrypoint' do
    response = post('/products', JSON.generate(attributes.merge('id' => 999)), 'CONTENT_TYPE' => 'application/json')

    expect(response.status).to eq(201)
    record = Product.first
    expect(record).not_to be_nil
    expect(record.id).not_to eq(999)
    payload = JSON.parse(response.body).fetch('product')
    expect(payload.fetch('id')).to eq(record.id)
    expect(payload.keys).to match_array(%w[id name description price_cents image_url category stock created_at updated_at])
  end

  it 'rejects missing required fields without inserting a record' do
    response = post('/products', '{}', 'CONTENT_TYPE' => 'application/json')

    expect(response.status).to eq(422)
    expect(Product.count).to eq(0)
  end

  it 'rejects an invalid field type without inserting a record' do
    attributes['name'] = []
    response = post('/products', JSON.generate(attributes), 'CONTENT_TYPE' => 'application/json')

    expect(response.status).to eq(400)
    expect(Product.count).to eq(0)
  end

  it 'lists records in ID order, including an empty collection' do
    expect(JSON.parse(get('/products').body)).to eq('products' => [])
    records = [create_record, create_record]
    response = get('/products')
    expect(response.status).to eq(200)
    expect(JSON.parse(response.body).fetch('products')).to eq(records)
  end

  it 'shows a single record' do
    record = create_record
    response = get("/products/#{record.fetch('id')}")
    expect(response.status).to eq(200)
    expect(JSON.parse(response.body).fetch('product')).to eq(record)
  end

  it 'updates permitted fields with PATCH, preserving omitted fields and the ID' do
    record = create_record
    changes = { 'name' => 'Updated', 'id' => 999 }
    response = patch("/products/#{record.fetch('id')}", changes.to_json)
    expect(response.status).to eq(200)
    payload = JSON.parse(response.body).fetch('product')
    expect(payload.fetch('id')).to eq(record.fetch('id'))
    expect(payload.fetch('name')).to eq('Updated')
    expect(payload.except('name', 'updated_at')).to eq(record.except('name', 'updated_at'))
    get("/products/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('product')).to eq(payload)
    expect(Product.count).to eq(1)
  end

  it 'updates permitted fields with PUT, preserving omitted fields and the ID' do
    record = create_record
    changes = { 'name' => 'Updated', 'id' => 999 }
    response = put("/products/#{record.fetch('id')}", changes.to_json)
    expect(response.status).to eq(200)
    payload = JSON.parse(response.body).fetch('product')
    expect(payload.fetch('id')).to eq(record.fetch('id'))
    expect(payload.fetch('name')).to eq('Updated')
    expect(payload.except('name', 'updated_at')).to eq(record.except('name', 'updated_at'))
    get("/products/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('product')).to eq(payload)
    expect(Product.count).to eq(1)
  end

  it 'rejects a array name update without changing stored data' do
    record = create_record
    patch("/products/#{record.fetch('id')}", { name: [] }.to_json)
    expect(last_response.status).to eq(400)
    get("/products/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('product')).to eq(record)
  end

  it 'rejects a null name update without changing stored data' do
    record = create_record
    patch("/products/#{record.fetch('id')}", { name: nil }.to_json)
    expect(last_response.status).to eq(400)
    get("/products/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('product')).to eq(record)
  end

  it 'rejects a blank name update without changing stored data' do
    record = create_record
    patch("/products/#{record.fetch('id')}", { name: '' }.to_json)
    expect(last_response.status).to eq(422)
    get("/products/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('product')).to eq(record)
  end

  it 'deletes a record and returns its public attributes' do
    record = create_record
    response = delete("/products/#{record.fetch('id')}")
    expect(response.status).to eq(200)
    expect(JSON.parse(response.body).fetch('product')).to eq(record)
    expect(Product.count).to eq(0)
    expect(get("/products/#{record.fetch('id')}").status).to eq(404)
  end

  it 'returns 404 for GET of a missing record' do
    get('/products/999999')
    expect(last_response.status).to eq(404)
    expect(Product.count).to eq(0)
  end

  it 'returns 404 for PATCH of a missing record' do
    patch('/products/999999', attributes.to_json)
    expect(last_response.status).to eq(404)
    expect(Product.count).to eq(0)
  end

  it 'returns 404 for PUT of a missing record' do
    put('/products/999999', attributes.to_json)
    expect(last_response.status).to eq(404)
    expect(Product.count).to eq(0)
  end

  it 'returns 404 for DELETE of a missing record' do
    delete('/products/999999')
    expect(last_response.status).to eq(404)
    expect(Product.count).to eq(0)
  end

  it 'rejects the disabled legacy POST update without changing data' do
    record = create_record
    post("/products/#{record.fetch('id')}", { name: 'Changed' }.to_json)
    expect(last_response.status).to eq(405)
    get("/products/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('product')).to eq(record)
  end

  it 'rejects zero limit' do
    get '/products', limit: 0
    expect(last_response.status).to eq(400)
  end

  it 'rejects excessive limit' do
    get '/products', limit: 101
    expect(last_response.status).to eq(400)
  end

  it 'rejects negative offset' do
    get '/products', offset: -1
    expect(last_response.status).to eq(400)
  end

  it 'rejects excessive offset' do
    get '/products', offset: 10_001
    expect(last_response.status).to eq(400)
  end

  it 'filters before applying ordered pagination' do
    Product.create(attributes.merge('category' => 'Other'))
    Product.create(attributes.merge('name' => 'First'))
    second = Product.create(attributes.merge('name' => 'Second'))
    get '/products', category: 'Home', limit: 1, offset: 1
    expect(last_response.status).to eq(200)
    records = JSON.parse(last_response.body).fetch('products')
    expect(records.map { |record| record.fetch('id') }).to eq([second.id])
  end

  it 'persists zero price and stock through PUT' do
    record = create_record
    put("/products/#{record.fetch('id')}", { price_cents: 0, stock: 0 }.to_json)
    expect(last_response.status).to eq(200)
    expect(Product[record.fetch('id')].values).to include(price_cents: 0, stock: 0)
  end
end
