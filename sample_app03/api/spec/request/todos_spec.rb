# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Todo CRUD' do
  include Rack::Test::Methods

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp3::ROOT, 'config.ru')) }
  let(:attributes) { { 'title' => 'Example', 'description' => 'Keep me', 'completed' => true } }

  before do
    Todo.dataset.delete
    header 'CONTENT_TYPE', 'application/json'
  end

  it 'persists permitted fields and returns a 201 response through the Rack entrypoint' do
    post('/todos', attributes.merge('id' => 999, 'created_at' => '1900-01-01').to_json)

    expect(last_response.status).to eq(201)
    record = Todo.first
    expect(record).not_to be_nil
    expect(record.id).not_to eq(999)
    payload = JSON.parse(last_response.body).fetch('todo')
    expect(payload.fetch('id')).to eq(record.id)
    expect(payload.fetch('created_at')).not_to start_with('1900-01-01')
    expect(JSON.parse(last_response.body)).to include('message' => 'Todo created', 'custom_field' => 'Custom value for create')
    expect(payload.keys).to match_array(%w[id title description completed created_at updated_at impact effort confidence hypothesis])
  end

  it 'rejects missing required fields without inserting a record' do
    post('/todos', {}.to_json)

    expect(last_response.status).to eq(422)
    expect(Todo.count).to eq(0)
    payload = JSON.parse(last_response.body)
    expect(payload.fetch('error')).to eq('Validation failed')
    expect(payload.fetch('details')).to have_key('title')
  end

  it 'rejects an invalid field type without inserting a record' do
    attributes['title'] = []
    post('/todos', attributes.to_json)

    expect(last_response.status).to eq(400)
    expect(Todo.count).to eq(0)
  end

  def create_record
    post('/todos', attributes.to_json)
    expect(last_response.status).to eq(201)
    JSON.parse(last_response.body).fetch('todo')
  end

  it 'lists records in ID order, including an empty collection' do
    get('/todos')
    expect(JSON.parse(last_response.body)).to eq('todos' => [], 'custom_field' => 'Custom value for index')
    records = [create_record, create_record]
    get('/todos')
    expect(last_response.status).to eq(200)
    expect(JSON.parse(last_response.body)).to eq('todos' => records, 'custom_field' => 'Custom value for index')
  end

  it 'shows a single record' do
    record = create_record
    get("/todos/#{record.fetch('id')}")
    expect(last_response.status).to eq(200)
    expect(JSON.parse(last_response.body)).to eq(record)
  end

  it 'updates permitted fields with PUT, preserving omitted fields and the ID' do
    record = create_record
    changes = { 'title' => "Updated", 'id' => 999 }
    put("/todos/#{record.fetch('id')}",
        changes.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('todo')
    expect(payload.fetch('id')).to eq(record.fetch('id'))
    expect(payload.fetch('title')).to eq("Updated")
    expect(payload.except('title', 'updated_at')).to eq(record.except('title', 'updated_at'))
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(payload)
    expect(Todo.count).to eq(1)
  end

  it 'rejects an array title on PUT without changing stored data' do
    record = create_record
    put("/todos/#{record.fetch('id')}", { 'title' => [] }.to_json)
    expect(last_response.status).to eq(400)
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(record)
  end

  it 'rejects a null title on PUT without changing stored data' do
    record = create_record
    put("/todos/#{record.fetch('id')}", { 'title' => nil }.to_json)
    expect(last_response.status).to eq(422)
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(record)
  end

  it 'rejects a blank title on PUT without changing stored data' do
    record = create_record
    put("/todos/#{record.fetch('id')}", { 'title' => '' }.to_json)
    expect(last_response.status).to eq(422)
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(record)
  end

  it 'deletes a record and returns its public attributes' do
    record = create_record
    delete("/todos/#{record.fetch('id')}")
    expect(last_response.status).to eq(200)
    expect(JSON.parse(last_response.body)).to eq('message' => 'Todo deleted successfully', 'todo' => record, 'custom_field' => 'Custom value for delete')
    expect(Todo.count).to eq(0)
    get("/todos/#{record.fetch('id')}")
    expect(last_response.status).to eq(404)
  end

  it 'returns 404 for GET of a missing todo' do
    get('/todos/999999')
    expect(last_response.status).to eq(404)
    expect(Todo.count).to eq(0)
  end

  it 'returns 404 for PUT of a missing todo' do
    put('/todos/999999', attributes.to_json)
    expect(last_response.status).to eq(404)
    expect(Todo.count).to eq(0)
  end

  it 'returns 404 for PATCH of a missing todo' do
    patch('/todos/999999', attributes.to_json)
    expect(last_response.status).to eq(404)
    expect(Todo.count).to eq(0)
  end

  it 'returns 404 for DELETE of a missing todo' do
    delete('/todos/999999')
    expect(last_response.status).to eq(404)
    expect(Todo.count).to eq(0)
  end

  it 'returns an ordered page with only public attributes' do
    records = [create_record, create_record, create_record]
    get('/todos', limit: 1, offset: 1)
    expect(last_response.status).to eq(200)
    expect(JSON.parse(last_response.body)).to eq('todos' => [records[1]], 'custom_field' => 'Custom value for index')
  end

  it 'rejects a zero page limit' do
    get('/todos', limit: 0)
    expect(last_response.status).to eq(400)
  end

  it 'rejects a page limit above 100' do
    get('/todos', limit: 101)
    expect(last_response.status).to eq(400)
  end

  it 'rejects a negative page offset' do
    get('/todos', offset: -1)
    expect(last_response.status).to eq(400)
  end

  it 'rejects a page offset above 10000' do
    get('/todos', offset: 10_001)
    expect(last_response.status).to eq(400)
  end

  it 'updates through PATCH, preserving omitted fields and boolean false' do
    record = create_record
    patch("/todos/#{record.fetch('id')}", { title: 'Updated', completed: false }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body)
    expect(payload.fetch('message')).to eq('Todo updated')
    expect(payload.fetch('todo')).to include('title' => 'Updated', 'description' => 'Keep me', 'completed' => false)
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(payload.fetch('todo'))
    expect(Todo.count).to eq(1)
  end

  it 'updates through the legacy POST route, preserving omitted fields and boolean false' do
    record = create_record
    post("/todos/#{record.fetch('id')}", { title: 'Updated', completed: false }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body)
    expect(payload.fetch('message')).to eq('Todo updated')
    expect(payload.fetch('todo')).to include('title' => 'Updated', 'description' => 'Keep me', 'completed' => false)
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(payload.fetch('todo'))
    expect(Todo.count).to eq(1)
  end

  it 'deletes through the legacy POST route' do
    record = create_record
    post("/todos/#{record.fetch('id')}/delete")
    expect(last_response.status).to eq(200)
    expect(JSON.parse(last_response.body)).to eq('message' => 'Todo deleted successfully', 'todo' => record, 'custom_field' => 'Custom value for delete')
    expect(Todo.count).to eq(0)
  end

  it 'creates a todo with an optional description and default completed value' do
    post('/todos', { title: 'New todo' }.to_json)
    expect(last_response.status).to eq(201)
    payload = JSON.parse(last_response.body).fetch('todo')
    expect(payload).to include('title' => 'New todo', 'description' => nil, 'completed' => false)
    get("/todos/#{payload.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'rejects an overlong title on create without inserting a record' do
    post('/todos', attributes.merge('title' => 'X' * 101).to_json)
    expect(last_response.status).to eq(422)
    payload = JSON.parse(last_response.body)
    expect(payload.fetch('error')).to eq('Validation failed')
    expect(payload.fetch('details')).to have_key('title')
    expect(Todo.count).to eq(0)
  end

  it 'rejects an overlong title on PATCH without changing stored data' do
    record = create_record
    patch("/todos/#{record.fetch('id')}", { title: 'X' * 101 }.to_json)
    expect(last_response.status).to eq(422)
    payload = JSON.parse(last_response.body)
    expect(payload.fetch('error')).to eq('Validation failed')
    expect(payload.fetch('details')).to have_key('title')
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(record)
  end

  it 'updates only the description through PATCH' do
    record = create_record
    patch("/todos/#{record.fetch('id')}", { description: 'Updated description' }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('todo')
    expect(payload.fetch('description')).to eq('Updated description')
    expect(payload.except('description', 'updated_at')).to eq(record.except('description', 'updated_at'))
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'updates only completed through PATCH' do
    record = create_record
    patch("/todos/#{record.fetch('id')}", { completed: false }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('todo')
    expect(payload.fetch('completed')).to be(false)
    expect(payload.except('completed', 'updated_at')).to eq(record.except('completed', 'updated_at'))
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'updates every editable field through PATCH' do
    record = create_record
    changes = { 'title' => 'Updated', 'description' => 'New description', 'completed' => false }
    patch("/todos/#{record.fetch('id')}", changes.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('todo')
    expect(payload).to include(changes)
    expect(payload.fetch('id')).to eq(record.fetch('id'))
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'returns the todo error for legacy POST of a missing record' do
    post('/todos/999999', { title: 'Updated' }.to_json)
    expect(last_response.status).to eq(404)
    expect(JSON.parse(last_response.body).fetch('error')).to eq('Todo not found')
    expect(Todo.count).to eq(0)
  end
end
