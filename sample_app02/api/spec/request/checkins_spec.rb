# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Ritual check-ins' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp2::ROOT, 'config.ru')) }
  before do
    Todo.dataset.delete
    header 'CONTENT_TYPE', 'application/json'
  end

  it 'saves a weekly goal and cue with the ritual' do
    post('/todos', { title: 'Read one page', cue: 'make my morning coffee', weekly_goal: 5 }.to_json)
    expect(last_response.status).to eq(201)
    record = JSON.parse(last_response.body).fetch('todo')
    get("/todos/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body)).to include('weekly_goal' => 5, 'cue' => 'make my morning coffee')
  end

  it 'creates a dated check-in and includes it in a bounded week query' do
    ritual = Todo.create(title: 'Read')
    post('/checkins', { todo_id: ritual.id, day: '2026-01-05' }.to_json)
    expect(last_response.status).to eq(201)
    record = JSON.parse(last_response.body).fetch('checkin')
    get('/checkins', from: '2026-01-05', to: '2026-01-11')
    expect(JSON.parse(last_response.body).fetch('checkins')).to eq([record])
    get('/checkins', from: '2026-01-12', to: '2026-01-18')
    expect(JSON.parse(last_response.body).fetch('checkins')).to eq([])
  end

  it 'rejects a duplicate ritual and day without counting it twice' do
    ritual = Todo.create(title: 'Read')
    Checkin.create(todo_id: ritual.id, day: '2026-01-05')
    post('/checkins', { todo_id: ritual.id, day: '2026-01-05' }.to_json)
    expect(last_response.status).to eq(422)
    expect(Checkin.count).to eq(1)
  end

  it 'undoes only the selected check-in' do
    ritual = Todo.create(title: 'Read')
    selected = Checkin.create(todo_id: ritual.id, day: '2026-01-05')
    retained = Checkin.create(todo_id: ritual.id, day: '2026-01-06')
    delete("/checkins/#{selected.id}")
    expect(last_response.status).to eq(200)
    expect(Checkin.select_map(:id)).to eq([retained.id])
  end

  it 'rejects future check-ins' do
    ritual = Todo.create(title: 'Read')
    post('/checkins', { todo_id: ritual.id, day: (Date.today + 1).iso8601 }.to_json)
    expect(last_response.status).to eq(422)
    expect(Checkin.count).to eq(0)
  end

  it 'rejects an impossible calendar date' do
    ritual = Todo.create(title: 'Read')
    post('/checkins', { todo_id: ritual.id, day: '2026-02-30' }.to_json)
    expect(last_response.status).to eq(422)
    expect(Checkin.count).to eq(0)
  end

  it 'pauses new check-ins without erasing history' do
    ritual = Todo.create(title: 'Read', completed: true)
    Checkin.create(todo_id: ritual.id, day: '2026-01-05')
    post('/checkins', { todo_id: ritual.id, day: '2026-01-06' }.to_json)
    expect(last_response.status).to eq(422)
    expect(Checkin.count).to eq(1)
  end

  it 'removes check-in history when its ritual is deleted' do
    ritual = Todo.create(title: 'Read')
    Checkin.create(todo_id: ritual.id, day: '2026-01-05')
    delete("/todos/#{ritual.id}")
    expect(last_response.status).to eq(200)
    expect(Checkin.count).to eq(0)
  end

  it 'rejects goals larger than a week' do
    post('/todos', { title: 'Read', weekly_goal: 8 }.to_json)
    expect(last_response.status).to eq(422)
    expect(Todo.count).to eq(0)
  end
end
