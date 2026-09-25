# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Daily planning' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp1::ROOT, 'config.ru')) }
  before do
    Todo.dataset.delete
    header 'CONTENT_TYPE', 'application/json'
  end

  it 'persists a scheduled day, daypart and time budget' do
    post('/todos', { title: 'Draft the opening', scheduled_on: '2026-09-12', daypart: 'Morning', minutes: 45 }.to_json)
    expect(last_response.status).to eq(201)
    record = JSON.parse(last_response.body).fetch('todo')
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to include('scheduled_on' => '2026-09-12', 'daypart' => 'Morning', 'minutes' => 45)
  end

  it 'moves a plan back to the inbox while preserving its estimate' do
    record = Todo.create(title: 'Read', scheduled_on: '2026-09-12', minutes: 30)
    patch("/todos/#{record.id}", { scheduled_on: '' }.to_json)
    expect(last_response.status).to eq(200)
    expect(record.refresh.values).to include(scheduled_on: '', minutes: 30)
  end

  it 'rejects an impossible calendar date without changing the plan' do
    record = Todo.create(title: 'Read', scheduled_on: '2026-09-12')
    patch("/todos/#{record.id}", { scheduled_on: '2026-02-30', minutes: 40 }.to_json)
    expect(last_response.status).to eq(422)
    expect(record.refresh.values).to include(scheduled_on: '2026-09-12', minutes: 25)
  end

  it 'rejects a zero-minute budget' do
    post('/todos', { title: 'Read', minutes: 0 }.to_json)
    expect(last_response.status).to eq(422)
    expect(Todo.count).to eq(0)
  end

  it 'rejects an unknown daypart' do
    post('/todos', { title: 'Read', daypart: 'Someday' }.to_json)
    expect(last_response.status).to eq(422)
    expect(Todo.count).to eq(0)
  end
end
