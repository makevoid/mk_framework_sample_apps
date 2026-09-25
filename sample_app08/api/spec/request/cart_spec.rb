# frozen_string_literal: true

require_relative '../spec_helper'
require 'base64'

describe 'Single-user shopping cart and image uploads' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp8::ROOT, 'config.ru')) }
  let(:product) { Product.create(name: 'Cup', description: 'Stoneware', price_cents: 2800, stock: 3, category: 'Home', image_url: 'cup') }
  before do
    DB[:cart_items].delete
    Product.dataset.delete
    DB[:uploads].delete
    header 'CONTENT_TYPE', 'application/json'
  end

  def json
    JSON.parse(last_response.body)
  end

  it 'merges repeat additions, persists quantity edits and computes totals from current product prices' do
    post '/cart_items', { product_id: product.id, quantity: 1 }.to_json
    expect(last_response.status).to eq(201)
    post '/cart_items', { product_id: product.id, quantity: 1 }.to_json
    expect(last_response.status).to eq(201)
    get '/cart'
    expect(json).to include('quantity' => 2, 'total_cents' => 5600)
    id = json['items'][0]['id']
    patch "/cart_items/#{id}", { quantity: 3, product_id: 999 }.to_json
    expect(last_response.status).to eq(200)
    product.update(price_cents: 3000)
    get '/cart'
    expect(json['total_cents']).to eq(9000)
    delete "/cart_items/#{id}"
    get '/cart'
    expect(json).to include('items' => [], 'quantity' => 0, 'total_cents' => 0)
  end

  it 'rejects stock shortage without modifying the cart' do
    post '/cart_items', { product_id: product.id, quantity: 4 }.to_json
    expect(last_response.status).to eq(409), last_response.body
    expect(CartItem.count).to eq(0)
  end

  it 'rejects zero quantity without modifying the cart' do
    post '/cart_items', { product_id: product.id, quantity: 0 }.to_json
    expect(last_response.status).to eq(422), last_response.body
    expect(CartItem.count).to eq(0)
  end

  it 'rejects string quantity without modifying the cart' do
    post '/cart_items', { product_id: product.id, quantity: '2' }.to_json
    expect(last_response.status).to eq(400), last_response.body
    expect(CartItem.count).to eq(0)
  end

  it 'rejects missing product without modifying the cart' do
    post '/cart_items', { product_id: 999, quantity: 1 }.to_json
    expect(last_response.status).to eq(404), last_response.body
    expect(CartItem.count).to eq(0)
  end

  it 'removes cart items when their product is deleted' do
    post '/cart_items', { product_id: product.id, quantity: 1 }.to_json
    delete "/products/#{product.id}"
    expect(last_response.status).to eq(200)
    get '/cart'
    expect(json['items']).to eq([])
  end

  it 'uploads image bytes and serves them with the detected content type' do
    data = Base64.decode64('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aJ1sAAAAASUVORK5CYII=')
    post '/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64(data)}" }.to_json
    expect(last_response.status).to eq(201), last_response.body
    get json.fetch('image_url')
    expect(last_response.status).to eq(200)
    expect(last_response.content_type).to eq('image/png')
    expect(last_response.body.b).to eq(data)
    expect(last_response.headers['x-content-type-options']).to eq('nosniff')
    expect(last_response.headers['cache-control']).to eq('public, max-age=31536000, immutable')
  end

  it 'rejects SVG without storing an upload' do
    post '/uploads', { data: 'data:image/svg+xml;base64,PHN2Zz4=' }.to_json
    expect(last_response.status).to eq(400), last_response.body
    expect(DB[:uploads].count).to eq(0)
  end

  it 'rejects mismatched bytes without storing an upload' do
    post '/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64('this is not a PNG file')}" }.to_json
    expect(last_response.status).to eq(400), last_response.body
    expect(DB[:uploads].count).to eq(0)
  end

  it 'rejects invalid encoding without storing an upload' do
    post '/uploads', { data: 'data:image/jpeg;base64,===' }.to_json
    expect(last_response.status).to eq(400), last_response.body
    expect(DB[:uploads].count).to eq(0)
  end

  it 'rejects oversized request body without storing an upload' do
    post '/uploads', { data: 'x' * 8_000_000 }.to_json
    expect(last_response.status).to eq(413), last_response.body
    expect(DB[:uploads].count).to eq(0)
  end

  it 'paginates products and rejects invalid money and stock' do
    3.times { |i| product.class.create(product.values.except(:id).merge(name: "Product #{i}")) }
    get '/products?limit=1&offset=1'
    expect(json.fetch('products').length).to eq(1)
    patch "/products/#{product.id}", { price_cents: -1, stock: -1 }.to_json
    expect(last_response.status).to eq(422)
  end

  it 'saves a cart addition once and leaves product stock unchanged' do
    expect_any_instance_of(CartItem).to receive(:save).once.and_call_original
    post('/cart_items', { product_id: product.id, quantity: 1 }.to_json)
    expect(last_response.status).to eq(201)
    expect(CartItem.first.quantity).to eq(1)
    expect(product.refresh.stock).to eq(3)
  end

  it 'persists PUT quantity changes once without replacing the product' do
    item = CartItem.create(product_id: product.id, quantity: 1)
    expect_any_instance_of(CartItem).to receive(:save).once.and_call_original
    put("/cart_items/#{item.id}", { quantity: 2, product_id: 999 }.to_json)
    expect(last_response.status).to eq(200)
    expect(json.fetch('cart_item')).to include('id' => item.id, 'product_id' => product.id, 'quantity' => 2)
    expect(item.refresh.quantity).to eq(2)
    get '/cart'
    expect(json).to include('quantity' => 2, 'total_cents' => 5600)
    expect(product.refresh.stock).to eq(3)
  end

  it 'rolls back a repeated addition exceeding stock' do
    item = CartItem.create(product_id: product.id, quantity: 2)
    post('/cart_items', { product_id: product.id, quantity: 2 }.to_json)
    expect(last_response.status).to eq(409)
    expect(item.refresh.quantity).to eq(2)
    expect(CartItem.count).to eq(1)
  end

  it 'preserves the cart when a PUT exceeds stock' do
    item = CartItem.create(product_id: product.id, quantity: 2)
    put("/cart_items/#{item.id}", { quantity: 4 }.to_json)
    expect(last_response.status).to eq(409)
    expect(item.refresh.quantity).to eq(2)
  end

  it 'preserves the cart when an update omits quantity' do
    item = CartItem.create(product_id: product.id, quantity: 2)
    patch("/cart_items/#{item.id}", {}.to_json)
    expect(last_response.status).to eq(400)
    expect(item.refresh.quantity).to eq(2)
  end

  it 'destroys a cart item once and returns the removed record' do
    item = CartItem.create(product_id: product.id, quantity: 2)
    expect_any_instance_of(CartItem).to receive(:destroy).once.and_call_original
    delete("/cart_items/#{item.id}")
    expect(last_response.status).to eq(200)
    expect(json.fetch('cart_item')).to include('id' => item.id, 'product_id' => product.id, 'quantity' => 2)
    expect(CartItem[item.id]).to be_nil
    expect(product.refresh.stock).to eq(3)
  end

  it 'rejects image bytes over 5 MB within the JSON request limit' do
    data = "\x89PNG\r\n\x1a\n".b + "\x00\x00\x00\rIHDR".b + ('x' * 5_000_000)
    post('/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64(data)}" }.to_json)
    expect(last_response.status).to eq(400)
    expect(DB[:uploads].count).to eq(0)
  end
end
