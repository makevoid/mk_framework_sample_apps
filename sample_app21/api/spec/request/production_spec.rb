# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Batchline production' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(ROOT, 'config.ru'))
  def payload = JSON.parse(last_response.body)

  before do
    header 'CONTENT_TYPE', 'application/json'
    @supplier = Supplier.create(name: 'Northline', contact: 'Demo', lead_days: 5)
    @wood = Material.create(name: 'Wood', sku: 'WOOD', unit: 'pieces', reorder_point: 10)
    @brass = Material.create(name: 'Brass', sku: 'BRASS', unit: 'pieces', reorder_point: 5)
    @lot = StockLot.create(name: 'WOOD-A', material_id: @wood.id, supplier_id: @supplier.id, quantity: 20)
    @product = Product.create(name: 'Arc organizer', sku: 'ARC', description: 'Ash & brass')
    Component.create(product_id: @product.id, material_id: @wood.id, quantity: 2)
    @station = Workstation.create(name: 'Assembly', description: 'Main bench')
    @order = WorkOrder.create(name: 'Batch 1', product_id: @product.id, quantity: 5, due_on: Date.today + 7)
    @operation = Operation.create(name: 'Assemble', work_order_id: @order.id, workstation_id: @station.id, position: 1)
  end

  it 'reserves the entire recipe and prevents repeat allocation' do
    post '/actions', { action: 'reserve', id: @order.id }.to_json
    expect(last_response.status).to eq(200)
    expect(@lot.refresh.reserved).to eq(10)
    expect(@order.refresh.status).to eq('reserved')
    post '/actions', { action: 'reserve', id: @order.id }.to_json
    expect(last_response.status).to eq(409)
    expect(Reservation.count).to eq(1)
    expect(@lot.refresh.reserved).to eq(10)
  end

  it 'rolls back all earlier allocations when a later component is short' do
    Component.create(product_id: @product.id, material_id: @brass.id, quantity: 1)
    post '/actions', { action: 'reserve', id: @order.id }.to_json
    expect(last_response.status).to eq(409)
    expect(payload.to_s).to include('Insufficient Brass')
    expect(Reservation.count).to eq(0)
    expect(@lot.refresh.reserved).to eq(0)
    expect(@order.refresh.status).to eq('draft')
    expect(AuditEvent.count).to eq(0)
  end

  it 'allocates older lots first and splits a requirement across lots' do
    @lot.update(quantity: 4)
    newer = StockLot.create(name: 'WOOD-B', material_id: @wood.id, supplier_id: @supplier.id, quantity: 10)
    post '/actions', { action: 'reserve', id: @order.id }.to_json
    expect(last_response.status).to eq(200)
    expect(@lot.refresh.reserved).to eq(4)
    expect(newer.refresh.reserved).to eq(6)
  end

  it 'does not let a second order overbook already reserved stock' do
    @lot.update(quantity: 10)
    Workflow.reserve(id: @order.id)
    other = WorkOrder.create(name: 'Batch 2', product_id: @product.id, quantity: 1, due_on: Date.today + 8)
    Operation.create(name: 'Assemble', work_order_id: other.id, workstation_id: @station.id, position: 1)
    post '/actions', { action: 'reserve', id: other.id }.to_json
    expect(last_response.status).to eq(409)
    expect(other.refresh.status).to eq('draft')
    expect(@lot.refresh.reserved).to eq(10)
  end

  it 'cancels reserved work and releases stock exactly once' do
    Workflow.reserve(id: @order.id)
    post '/actions', { action: 'cancel_order', id: @order.id }.to_json
    expect(last_response.status).to eq(200)
    expect(@lot.refresh.reserved).to eq(0)
    expect(Reservation.first.status).to eq('released')
    post '/actions', { action: 'cancel_order', id: @order.id }.to_json
    expect(last_response.status).to eq(409)
    expect(@lot.refresh.quantity).to eq(20)
  end

  it 'requires reservation before starting an operation' do
    post '/actions', { action: 'start_operation', id: @operation.id }.to_json
    expect(last_response.status).to eq(409)
    expect(@operation.refresh.status).to eq('pending')
  end

  it 'requires earlier operations to finish before later operations start' do
    later = Operation.create(name: 'Pack', work_order_id: @order.id, workstation_id: @station.id, position: 2)
    Workflow.reserve(id: @order.id)
    post '/actions', { action: 'start_operation', id: later.id }.to_json
    expect(last_response.status).to eq(409)
    expect(later.refresh.status).to eq('pending')
  end

  it 'prevents two operations from occupying the same workstation' do
    Workflow.reserve(id: @order.id)
    other = WorkOrder.create(name: 'Batch 2', product_id: @product.id, quantity: 1, due_on: Date.today + 8)
    operation = Operation.create(name: 'Assemble', work_order_id: other.id, workstation_id: @station.id, position: 1)
    Workflow.reserve(id: other.id)
    post '/actions', { action: 'start_operation', id: @operation.id }.to_json
    expect(last_response.status).to eq(200)
    post '/actions', { action: 'start_operation', id: operation.id }.to_json
    expect(last_response.status).to eq(409)
    expect(operation.refresh.status).to eq('pending')
  end

  it 'blocks operations at a workstation under maintenance' do
    @station.update(status: 'maintenance')
    Workflow.reserve(id: @order.id)
    post '/actions', { action: 'start_operation', id: @operation.id }.to_json
    expect(last_response.status).to eq(409)
  end

  it 'consumes reserved materials only when the final operation completes' do
    later = Operation.create(name: 'Pack', work_order_id: @order.id, workstation_id: @station.id, position: 2)
    Workflow.reserve(id: @order.id)
    Workflow.start_operation(id: @operation.id)
    post '/actions', { action: 'finish_operation', id: @operation.id, notes: 'Assembled' }.to_json
    expect(last_response.status).to eq(200)
    expect(@lot.refresh.quantity).to eq(20)
    post '/actions', { action: 'start_operation', id: later.id }.to_json
    expect(last_response.status).to eq(200)
    post '/actions', { action: 'finish_operation', id: later.id, notes: 'Packed' }.to_json
    expect(last_response.status).to eq(200)
    expect(@lot.refresh.quantity).to eq(10)
    expect(@lot.reserved).to eq(0)
    expect(@order.refresh.status).to eq('quality')
    expect(ProductionRun.count).to eq(2)
    post '/actions', { action: 'finish_operation', id: later.id, notes: 'Repeat' }.to_json
    expect(last_response.status).to eq(409)
    expect(@lot.refresh.quantity).to eq(10)
  end

  it 'blocks dispatch after failed quality and allows it after a passing reinspection' do
    Workflow.reserve(id: @order.id)
    Workflow.start_operation(id: @operation.id)
    Workflow.finish_operation(id: @operation.id)
    post '/actions', { action: 'quality_check', id: @order.id, result: 'fail', notes: 'Surface needs review' }.to_json
    expect(last_response.status).to eq(200)
    expect(@order.refresh.status).to eq('blocked')
    post '/actions', { action: 'ship', id: @order.id, name: 'DISPATCH-1' }.to_json
    expect(last_response.status).to eq(409)
    expect(Shipment.count).to eq(0)
    post '/actions', { action: 'quality_check', id: @order.id, result: 'pass', notes: 'Surface rechecked' }.to_json
    expect(last_response.status).to eq(200)
    post '/actions', { action: 'ship', id: @order.id, name: 'DISPATCH-1' }.to_json
    expect(last_response.status).to eq(200)
    expect(@order.refresh.status).to eq('shipped')
    expect(Shipment.first.quantity).to eq(5)
    expect(QualityCheck.count).to eq(2)
  end

  it 'rolls back an invalid shipment without losing quality approval' do
    @order.update(status: 'ready')
    post '/actions', { action: 'ship', id: @order.id, name: '' }.to_json
    expect(last_response.status).to eq(422)
    expect(@order.refresh.status).to eq('ready')
    expect(Shipment.count).to eq(0)
  end

  it 'receives positive stock through an immutable lot record' do
    post '/actions', { action: 'receive_stock', name: 'BRS-A', material_id: @brass.id, supplier_id: @supplier.id, quantity: 30 }.to_json
    expect(last_response.status).to eq(200)
    expect(payload['record']['quantity']).to eq(30)
    expect(payload['record']['reserved']).to eq(0)
  end

  it 'rejects negative stock without creating a lot or audit event' do
    post '/actions', { action: 'receive_stock', name: 'BRS-A', material_id: @brass.id, supplier_id: @supplier.id, quantity: -3 }.to_json
    expect(last_response.status).to eq(422)
    expect(StockLot.count).to eq(1)
    expect(AuditEvent.count).to eq(0)
  end

  it 'locks recipes while production is active' do
    Workflow.reserve(id: @order.id)
    component = Component.first
    patch "/components/#{component.id}", { quantity: 8, version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(component.refresh.quantity).to eq(2)
  end

  it 'protects work order status from ordinary field edits' do
    patch "/work_orders/#{@order.id}", { name: 'Renamed', status: 'shipped', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    expect(@order.refresh.name).to eq('Renamed')
    expect(@order.status).to eq('draft')
  end

  it 'requires an optimistic version for updates' do
    patch "/products/#{@product.id}", { name: 'Updated' }.to_json
    expect(last_response.status).to eq(400)
    expect(@product.refresh.name).to eq('Arc organizer')
  end

  it 'updates with PUT while preserving omitted attributes' do
    put "/products/#{@product.id}", { name: 'PUT product', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    expect(@product.refresh.name).to eq('PUT product')
    expect(@product.description).to eq('Ash & brass')
  end

  it 'retains legacy POST updates' do
    post "/products/#{@product.id}", { name: 'Legacy product', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    expect(@product.refresh.name).to eq('Legacy product')
  end

  it 'deletes an unused product with DELETE' do
    product = Product.create(name: 'Unused', sku: 'UNUSED', description: '')
    delete "/products/#{product.id}"
    expect(last_response.status).to eq(200)
    expect(Product[product.id]).to be_nil
  end

  it 'protects referenced materials from deletion' do
    delete "/materials/#{@wood.id}"
    expect(last_response.status).to eq(409)
    expect(Material[@wood.id]).not_to be_nil
  end

  it 'rejects impossible dates without saving a work order' do
    post '/work_orders', { name: 'Invalid date', product_id: @product.id, quantity: 1, due_on: '2026-02-30' }.to_json
    expect(last_response.status).to eq(400)
    expect(WorkOrder.count).to eq(1)
  end

  it 'rejects changing material units after stock receipt' do
    patch "/materials/#{@wood.id}", { unit: 'kg', version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(@wood.refresh.unit).to eq('pieces')
  end

  it 'prevents operations from moving to another work order' do
    other = WorkOrder.create(name: 'Other', product_id: @product.id, quantity: 1, due_on: Date.today)
    patch "/operations/#{@operation.id}", { work_order_id: other.id, version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(@operation.refresh.work_order_id).to eq(@order.id)
  end

  it 'reports low material availability after reservations' do
    @wood.update(reorder_point: 15)
    Workflow.reserve(id: @order.id)
    get '/dashboard'
    expect(last_response.status).to eq(200)
    expect(payload['attention']).to include('id' => @wood.id, 'name' => 'Wood', 'status' => '10 pieces available')
  end
end
