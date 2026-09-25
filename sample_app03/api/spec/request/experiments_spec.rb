# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Experiment estimates' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp3::ROOT, 'config.ru')) }
  before do
    Todo.dataset.delete
    header 'CONTENT_TYPE', 'application/json'
  end

  it 'persists a hypothesis with independent impact, effort and confidence ratings' do
    post('/todos', { title: 'Try a shorter signup', hypothesis: 'One field improves completion', impact: 5, effort: 2, confidence: 80 }.to_json)
    expect(last_response.status).to eq(201)
    record = JSON.parse(last_response.body).fetch('todo')
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to include('hypothesis' => 'One field improves completion', 'impact' => 5, 'effort' => 2, 'confidence' => 80)
  end

  it 'preserves a zero-confidence estimate through partial PUT' do
    record = Todo.create(title: 'Try it', impact: 5, effort: 2, hypothesis: 'A small test')
    put("/todos/#{record.id}", { confidence: 0 }.to_json)
    expect(last_response.status).to eq(200)
    expect(record.refresh.values).to include(confidence: 0, impact: 5, effort: 2, hypothesis: 'A small test')
  end

  it 'rejects zero effort to keep priority calculations defined' do
    record = Todo.create(title: 'Try it')
    patch("/todos/#{record.id}", { effort: 0, impact: 5 }.to_json)
    expect(last_response.status).to eq(422)
    expect(record.refresh.values).to include(effort: 3, impact: 3)
  end

  it 'rejects confidence above one hundred percent' do
    post('/todos', { title: 'Try it', confidence: 101 }.to_json)
    expect(last_response.status).to eq(422)
    expect(Todo.count).to eq(0)
  end
end
