# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Partial updates and retained POST routes' do
  include Rack::Test::Methods

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp5::ROOT, 'config.ru')) }

  before do
    header 'CONTENT_TYPE', 'application/json'
    Comment.dataset.delete
    Card.dataset.delete
    @card = Card.create(title: 'Original', description: 'Keep me')
    @comment = Comment.create(card_id: @card.id, content: 'Original', author: 'Alice')
  end

  it 'persists permitted card fields with PUT and preserves omitted fields' do
    put("/cards/#{@card.id}", { title: 'Updated', id: 999 }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('card')
    expect(payload).to include('id' => @card.id, 'title' => 'Updated', 'description' => 'Keep me')
    get("/cards/#{@card.id}")
    expect(JSON.parse(last_response.body).fetch('card')).to eq(payload)

    put("/cards/#{@card.id}", { title: [] }.to_json)
    expect(last_response.status).to eq(400)
    get("/cards/#{@card.id}")
    expect(JSON.parse(last_response.body).fetch('card')).to eq(payload)
  end

  it 'persists a partial card update through legacy POST' do
    post("/cards/#{@card.id}", { title: 'Updated' }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('card')
    expect(payload).to include('id' => @card.id, 'title' => 'Updated', 'description' => 'Keep me')
    get("/cards/#{@card.id}")
    expect(JSON.parse(last_response.body).fetch('card')).to eq(payload)
  end

  it 'persists a nested comment PUT without allowing a parent or ID change' do
    other = Card.create(title: 'Other')
    put("/cards/#{@card.id}/comments/#{@comment.id}", { content: 'Updated', card_id: other.id, id: 999 }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('comment')
    expect(payload).to include('id' => @comment.id, 'card_id' => @card.id, 'content' => 'Updated', 'author' => 'Alice')
    get("/cards/#{@card.id}/comments/#{@comment.id}")
    expect(JSON.parse(last_response.body)).to eq(payload)

    put("/cards/#{@card.id}/comments/#{@comment.id}", { content: [] }.to_json)
    expect(last_response.status).to eq(400)
    get("/cards/#{@card.id}/comments/#{@comment.id}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'persists a nested comment update through legacy POST' do
    post("/cards/#{@card.id}/comments/#{@comment.id}", { content: 'Updated' }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('comment')
    expect(payload).to include('card_id' => @card.id, 'content' => 'Updated', 'author' => 'Alice')
    get("/cards/#{@card.id}/comments/#{@comment.id}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'persists a partial comment update through the shallow PUT route' do
    put("/comments/#{@comment.id}", { author: nil }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('comment')
    expect(payload).to include('card_id' => @card.id, 'content' => 'Original', 'author' => nil)
    get("/comments/#{@comment.id}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'persists a partial comment update through the shallow legacy POST route' do
    post("/comments/#{@comment.id}", { content: 'Updated' }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('comment')
    expect(payload).to include('card_id' => @card.id, 'content' => 'Updated', 'author' => 'Alice')
    get("/comments/#{@comment.id}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'creates one card with defaults and ignores protected fields' do
    expect_any_instance_of(Card).to receive(:save).once.and_call_original
    post('/cards', { title: 'New', id: 999_999, created_at: '2000-01-01' }.to_json)
    expect(last_response.status).to eq(201)
    payload = JSON.parse(last_response.body).fetch('card')
    expect(payload).to include('title' => 'New', 'description' => nil, 'status' => 'Todo')
    expect(payload.fetch('id')).not_to eq(999_999)
    expect(Card[payload.fetch('id')].created_at.year).to eq(Time.now.year)
    get("/cards/#{payload.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('card')).to eq(payload)
  end

  it 'saves a PATCH once and allows clearing description' do
    expect_any_instance_of(Card).to receive(:save).once.and_call_original
    patch("/cards/#{@card.id}", { description: nil }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('card')
    expect(payload).to include('title' => 'Original', 'description' => nil)
    expect(@card.refresh.description).to be_nil
    get("/cards/#{@card.id}")
    expect(JSON.parse(last_response.body).fetch('card')).to eq(payload)
  end
end
