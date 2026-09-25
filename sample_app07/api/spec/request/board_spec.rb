# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Three-column Kanban board' do
  include Rack::Test::Methods

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp7::ROOT, 'config.ru')) }

  before { header 'CONTENT_TYPE', 'application/json' }

  def response_data
    JSON.parse(last_response.body, symbolize_names: true)
  end

  def create_card(title, **attributes)
    post('/cards', { title: title, **attributes }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    response_data.fetch(:card)
  end

  def expect_lane(status, *ids)
    cards = Card.where(status: status, archived: false).order(:position).all
    expect(cards.map(&:id)).to eq(ids)
    expect(cards.map(&:position)).to eq((0...ids.length).to_a)
  end

  before do
    Comment.dataset.delete
    Card.dataset.delete
  end

  it 'always returns the three fixed columns, including empty columns' do
    get '/board'
    expect(last_response.status).to eq(200)
    expect(response_data).to include(total: 0, limit: 25, offset: 0)
    expect(response_data[:columns]).to eq(Card::STATUSES.map { |status| { status: status, total: 0, cards: [] } })
    head '/board'
    expect(last_response.status).to eq(200)
    expect(last_response.body).to eq('')
    post '/board', { status: 'Review' }.to_json
    expect(last_response.status).to eq(405)
  end

  it 'creates defaults and appends cards to their column' do
    first = create_card('First')
    second = create_card('Second')
    expect(first).to include(status: 'Todo', priority: 'normal', archived: false, position: 0, assignee: nil, due_date: nil)
    expect(first[:created_at]).not_to be_nil
    expect(first[:updated_at]).not_to be_nil
    expect_lane('Todo', first[:id], second[:id])
  end

  it 'inserts at a requested position without reordering other columns' do
    first = create_card('First')
    second = create_card('Second')
    other = create_card('Other', status: 'Done')
    inserted = create_card('Inserted', position: 1)
    expect_lane('Todo', first[:id], inserted[:id], second[:id])
    expect_lane('Done', other[:id])
  end

  it 'moves in both directions within a column and handles no-op moves' do
    first, second, third = %w[First Second Third].map { |title| create_card(title) }
    patch("/cards/#{first[:id]}/move", { position: 2 }.to_json)
    expect(last_response.status).to eq(200)
    expect(response_data[:message]).to eq('Card moved')
    expect_lane('Todo', second[:id], third[:id], first[:id])
    patch("/cards/#{first[:id]}/move", { position: 0 }.to_json)
    expect(last_response.status).to eq(200)
    expect_lane('Todo', first[:id], second[:id], third[:id])
    patch("/cards/#{second[:id]}/move", { position: 1 }.to_json)
    expect(last_response.status).to eq(200)
    expect_lane('Todo', first[:id], second[:id], third[:id])
  end

  it 'moves across columns, compacts the source, and inserts in the destination' do
    first = create_card('First')
    second = create_card('Second')
    other = create_card('Other', status: 'In Progress')
    patch("/cards/#{first[:id]}/move", { status: 'In Progress', position: 0 }.to_json)
    expect(last_response.status).to eq(200)
    expect_lane('Todo', second[:id])
    expect_lane('In Progress', first[:id], other[:id])
    patch("/cards/#{second[:id]}", { status: 'In Progress' }.to_json)
    expect(last_response.status).to eq(200)
    expect_lane('Todo')
    expect_lane('In Progress', first[:id], other[:id], second[:id])
    patch("/cards/#{first[:id]}/move", { status: 'Done' }.to_json)
    expect(last_response.status).to eq(200)
    expect_lane('Done', first[:id])
    patch("/cards/#{first[:id]}/move", { status: 'Todo' }.to_json)
    expect(last_response.status).to eq(200)
    expect_lane('Todo', first[:id])
  end

  it 'supports ordering through PUT' do
    first, second = %w[First Second].map { |title| create_card(title) }
    put("/cards/#{second[:id]}", { position: 0, title: 'Updated' }.to_json)
    expect(last_response.status).to eq(200)
    expect(response_data[:card][:title]).to eq('Updated')
    expect_lane('Todo', second[:id], first[:id])
  end

  it 'rolls back every position and attribute on failed validation' do
    first = create_card('First')
    create_card('Second')
    create_card('Other', status: 'Done')
    before = Card.order(:id).all.map(&:values)
    patch("/cards/#{first[:id]}", { status: 'Done', position: 0, title: '' }.to_json)
    expect(last_response.status).to eq(422)
    expect(Card.order(:id).all.map(&:values)).to eq(before)
    post('/cards', { position: 0, title: '' }.to_json)
    expect(last_response.status).to eq(422)
    expect(Card.order(:id).all.map(&:values)).to eq(before)
  end

  it 'rejects an out-of-bounds position without changing the board' do
    first = create_card('First')
    patch("/cards/#{first[:id]}/move", { position: 1 }.to_json)
    expect(last_response.status).to eq(422)
    expect(response_data[:details]).to have_key(:position)
    post('/cards', { title: 'Invalid', status: 'Done', position: 1 }.to_json)
    expect(last_response.status).to eq(422)
    expect_lane('Todo', first[:id])
    expect_lane('Done')
  end

  it 'rejects a negative position' do
    first = create_card('First')
    patch("/cards/#{first[:id]}/move", { position: -1 }.to_json)
    expect(last_response.status).to eq(400)
    expect_lane('Todo', first[:id])
  end

  it 'rejects a decimal string position' do
    first = create_card('First')
    patch("/cards/#{first[:id]}/move", { position: '1.2' }.to_json)
    expect(last_response.status).to eq(400)
    expect_lane('Todo', first[:id])
  end

  it 'rejects a float position' do
    first = create_card('First')
    patch("/cards/#{first[:id]}/move", { position: 1.5 }.to_json)
    expect(last_response.status).to eq(400)
    expect_lane('Todo', first[:id])
  end

  it 'rejects a null position' do
    first = create_card('First')
    patch("/cards/#{first[:id]}/move", { position: nil }.to_json)
    expect(last_response.status).to eq(400)
    expect_lane('Todo', first[:id])
  end

  it 'rejects a boolean position' do
    first = create_card('First')
    patch("/cards/#{first[:id]}/move", { position: true }.to_json)
    expect(last_response.status).to eq(400)
    expect_lane('Todo', first[:id])
  end

  it 'rejects a array position' do
    first = create_card('First')
    patch("/cards/#{first[:id]}/move", { position: [] }.to_json)
    expect(last_response.status).to eq(400)
    expect_lane('Todo', first[:id])
  end

  it 'rejects a object position' do
    first = create_card('First')
    patch("/cards/#{first[:id]}/move", { position: {} }.to_json)
    expect(last_response.status).to eq(400)
    expect_lane('Todo', first[:id])
  end

  it 'rejects empty moves, unknown columns, and missing cards' do
    first = create_card('First')
    patch("/cards/#{first[:id]}/move", { title: 'Ignored' }.to_json)
    expect(last_response.status).to eq(400)
    patch("/cards/#{first[:id]}/move", { status: 'Review' }.to_json)
    expect(last_response.status).to eq(422)
    patch('/cards/999999/move', { position: 0 }.to_json)
    expect(last_response.status).to eq(404)
    expect_lane('Todo', first[:id])
  end

  it 'archives, lists the archive, and restores at a requested position with comments intact' do
    first, second = %w[First Second].map { |title| create_card(title) }
    comment = Comment.create(card_id: first[:id], content: 'Keep me')
    patch("/cards/#{first[:id]}", { archived: true }.to_json)
    expect(last_response.status).to eq(200)
    expect(response_data[:card]).to include(archived: true, position: nil)
    expect_lane('Todo', second[:id])
    get '/cards'
    expect(response_data.map { |card| card[:id] }).to eq([second[:id]])
    get '/cards', archived: 'true'
    expect(response_data.map { |card| card[:id] }).to eq([first[:id]])
    get '/board'
    expect(response_data[:total]).to eq(1)
    get "/cards/#{first[:id]}"
    expect(response_data[:comments].map { |item| item[:id] }).to eq([comment.id])
    patch("/cards/#{first[:id]}/move", { status: 'Done' }.to_json)
    expect(last_response.status).to eq(409)
    patch("/cards/#{first[:id]}", { archived: false, position: 0 }.to_json)
    expect(last_response.status).to eq(200)
    expect_lane('Todo', first[:id], second[:id])
  end

  it 'appends restored cards and can create archived cards without a position' do
    archived = create_card('Archived', archived: true)
    active = create_card('Active')
    expect(archived[:position]).to be_nil
    patch("/cards/#{archived[:id]}", { archived: false }.to_json)
    expect(last_response.status).to eq(200)
    expect_lane('Todo', active[:id], archived[:id])
    patch("/cards/#{active[:id]}", { archived: true, position: 0 }.to_json)
    expect(last_response.status).to eq(400)
    expect_lane('Todo', active[:id], archived[:id])
  end

  it 'deletes with cascading comments and compacts positions once' do
    first, second, third = %w[First Second Third].map { |title| create_card(title) }
    comment = Comment.create(card_id: second[:id], content: 'Delete me')
    expect_any_instance_of(Card).to receive(:before_destroy).once.and_call_original
    delete "/cards/#{second[:id]}"
    expect(last_response.status).to eq(200)
    expect(Comment[comment.id]).to be_nil
    expect_lane('Todo', first[:id], third[:id])
  end

  it 'deletes archived cards without shifting active positions' do
    active = create_card('Active')
    archived = create_card('Archived', archived: true)
    delete "/cards/#{archived[:id]}"
    expect(last_response.status).to eq(200)
    expect_lane('Todo', active[:id])
  end

  it 'saves each create and update exactly once, and updates timestamps' do
    calls = 0
    allow_any_instance_of(Card).to receive(:save).and_wrap_original do |original, *args|
      calls += 1
      original.call(*args)
    end
    first = create_card('First')
    expect(calls).to eq(1)
    old = Time.now - 3600
    Card.where(id: first[:id]).update(updated_at: old)
    patch("/cards/#{first[:id]}", { title: 'Updated' }.to_json)
    expect(last_response.status).to eq(200)
    expect(calls).to eq(2)
    expect(Card[first[:id]].updated_at).to be > old
  end

  it 'stores priority, assignee and a due date and clears nullable fields' do
    card = create_card('Release', description: 'Ship it', priority: 'urgent', assignee: 'Alice', due_date: '2026-09-30')
    expect(card).to include(priority: 'urgent', assignee: 'Alice', due_date: '2026-09-30')
    patch("/cards/#{card[:id]}", { description: nil, assignee: nil, due_date: nil }.to_json)
    expect(last_response.status).to eq(200)
    expect(response_data[:card]).to include(description: nil, assignee: nil, due_date: nil, priority: 'urgent')
  end

  it 'rejects an invalid unknown priority' do
    post('/cards', { title: 'Invalid', priority: 'critical' }.to_json)
    expect(last_response.status).to eq(422)
    expect(Card.count).to eq(0)
  end

  it 'rejects an invalid impossible calendar date' do
    post('/cards', { title: 'Invalid', due_date: '2026-02-30' }.to_json)
    expect(last_response.status).to eq(422)
    expect(Card.count).to eq(0)
  end

  it 'rejects an invalid unformatted date' do
    post('/cards', { title: 'Invalid', due_date: '20260930' }.to_json)
    expect(last_response.status).to eq(422)
    expect(Card.count).to eq(0)
  end

  it 'rejects an invalid empty date' do
    post('/cards', { title: 'Invalid', due_date: '' }.to_json)
    expect(last_response.status).to eq(422)
    expect(Card.count).to eq(0)
  end

  it 'rejects an invalid long assignee' do
    post('/cards', { title: 'Invalid', assignee: 'x' * 101 }.to_json)
    expect(last_response.status).to eq(422)
    expect(Card.count).to eq(0)
  end

  it 'rejects an invalid long description' do
    post('/cards', { title: 'Invalid', description: 'x' * 10_001 }.to_json)
    expect(last_response.status).to eq(422)
    expect(Card.count).to eq(0)
  end

  it 'ignores client IDs and timestamps' do
    card = create_card('Safe', id: 999_999, created_at: '2000-01-01', updated_at: '2000-01-01')
    expect(card[:id]).not_to eq(999_999)
    expect(Card[card[:id]].created_at.year).to eq(Time.now.year)
    expect(Card.count).to eq(1)
  end

  it 'paginates each column independently and includes full filtered counts' do
    cards = Card::STATUSES.to_h do |status|
      [status, 3.times.map { |index| create_card("#{status} #{index}", status: status) }]
    end
    get '/board', limit: 1, offset: 1
    expect(last_response.status).to eq(200)
    expect(response_data).to include(total: 9, limit: 1, offset: 1)
    response_data[:columns].each do |column|
      expect(column[:total]).to eq(3)
      expect(column[:cards].map { |card| card[:id] }).to eq([cards[column[:status]][1][:id]])
    end
    get '/cards', status: 'In Progress', limit: 1, offset: 2
    expect(response_data.map { |card| card[:id] }).to eq([cards['In Progress'][2][:id]])
    get '/board', offset: 100
    expect(response_data[:total]).to eq(9)
    expect(response_data[:columns].flat_map { |column| column[:cards] }).to be_empty
  end

  it 'filters and searches the board and cards using literal case-insensitive text' do
    target = create_card('Fix LOGIN 100%_bug', description: 'Authentication', status: 'In Progress', priority: 'high', assignee: 'Alice')
    create_card('Fix login 100XXbug', priority: 'low', assignee: 'Bob')
    get '/cards', q: 'login', priority: 'high', assignee: 'Alice', status: 'In Progress'
    expect(last_response.status).to eq(200)
    expect(response_data.map { |card| card[:id] }).to eq([target[:id]])
    get '/cards', q: '100%_'
    expect(response_data.map { |card| card[:id] }).to eq([target[:id]])
    get '/board', q: 'AUTHENTICATION'
    expect(response_data[:total]).to eq(1)
    expect(response_data[:columns].map { |column| column[:total] }).to eq([0, 1, 0])
  end

  it 'filters overdue cards, excluding Done and cards due today' do
    overdue = create_card('Late', due_date: (Date.today - 1).iso8601)
    done = create_card('Finished', due_date: (Date.today - 1).iso8601, status: 'Done')
    today = create_card('Today', due_date: Date.today.iso8601)
    undated = create_card('Undated')
    get '/cards', overdue: 'true'
    expect(response_data.map { |card| card[:id] }).to eq([overdue[:id]])
    get '/cards', overdue: 'false'
    expect(response_data.map { |card| card[:id] }).to contain_exactly(done[:id], today[:id], undated[:id])
  end

  it 'rejects unknown status on cards' do
    get '/cards', status: 'Review'
    expect(last_response.status).to eq(400)
  end

  it 'rejects unknown status on board' do
    get '/board', status: 'Review'
    expect(last_response.status).to eq(400)
  end

  it 'rejects unknown priority on cards' do
    get '/cards', priority: 'bad'
    expect(last_response.status).to eq(400)
  end

  it 'rejects unknown priority on board' do
    get '/board', priority: 'bad'
    expect(last_response.status).to eq(400)
  end

  it 'rejects invalid archived boolean on cards' do
    get '/cards', archived: 'maybe'
    expect(last_response.status).to eq(400)
  end

  it 'rejects invalid archived boolean on board' do
    get '/board', archived: 'maybe'
    expect(last_response.status).to eq(400)
  end

  it 'rejects invalid overdue boolean on cards' do
    get '/cards', overdue: 'maybe'
    expect(last_response.status).to eq(400)
  end

  it 'rejects invalid overdue boolean on board' do
    get '/board', overdue: 'maybe'
    expect(last_response.status).to eq(400)
  end

  it 'rejects zero limit on cards' do
    get '/cards', limit: 0
    expect(last_response.status).to eq(400)
  end

  it 'rejects zero limit on board' do
    get '/board', limit: 0
    expect(last_response.status).to eq(400)
  end

  it 'rejects excessive limit on cards' do
    get '/cards', limit: 101
    expect(last_response.status).to eq(400)
  end

  it 'rejects excessive limit on board' do
    get '/board', limit: 101
    expect(last_response.status).to eq(400)
  end

  it 'rejects negative offset on cards' do
    get '/cards', offset: -1
    expect(last_response.status).to eq(400)
  end

  it 'rejects negative offset on board' do
    get '/board', offset: -1
    expect(last_response.status).to eq(400)
  end

  it 'rejects excessive offset on cards' do
    get '/cards', offset: 10_001
    expect(last_response.status).to eq(400)
  end

  it 'rejects excessive offset on board' do
    get '/board', offset: 10_001
    expect(last_response.status).to eq(400)
  end

  it 'rejects long search on cards' do
    get '/cards', q: 'x' * 201
    expect(last_response.status).to eq(400)
  end

  it 'rejects long search on board' do
    get '/board', q: 'x' * 201
    expect(last_response.status).to eq(400)
  end

  it 'directs archive browsing to the cards endpoint' do
    get '/board', archived: 'true'
    expect(last_response.status).to eq(400)
  end

  it 'rejects array request bodies without inserting a card' do
    post '/cards', '[]'
    expect(last_response.status).to eq(400)
    expect(Card.count).to eq(0)
  end

  it 'rejects malformed request bodies without inserting a card' do
    post '/cards', '{'
    expect(last_response.status).to eq(400)
    expect(Card.count).to eq(0)
  end

  it 'rejects null request bodies without inserting a card' do
    post '/cards', 'null'
    expect(last_response.status).to eq(400)
    expect(Card.count).to eq(0)
  end

  it 'supports ordering through legacy POST updates with a string position' do
    first, second = %w[First Second].map { |title| create_card(title) }
    post("/cards/#{first[:id]}", { position: '1' }.to_json)
    expect(last_response.status).to eq(200)
    expect_lane('Todo', second[:id], first[:id])
    expect(Card[first[:id]].position).to eq(1)
  end
end
