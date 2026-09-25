# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Production delivery' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp5::ROOT, 'config.ru')) }
  before do
    Card.dataset.delete
    header 'CONTENT_TYPE', 'application/json'
  end

  it 'persists a discipline, date and blocker with the job ticket' do
    post('/cards', { title: 'Autumn film', deliverable: 'Film', due_on: '2026-09-20', blocker: 'Sound mix', brief_ready: true }.to_json)
    expect(last_response.status).to eq(201)
    record = JSON.parse(last_response.body).fetch('card')
    get("/cards/#{record.fetch('id')}")
    expect(JSON.parse(last_response.body).fetch('card')).to include('deliverable' => 'Film', 'due_on' => '2026-09-20', 'blocker' => 'Sound mix', 'brief_ready' => true)
  end

  it 'delivers a fully checked and unblocked job and safely repeats delivery' do
    card = Card.create(title: 'Autumn film', brief_ready: true, proof_ready: true, approved: true)
    post('/deliveries', { card_id: card.id }.to_json)
    expect(last_response.status).to eq(200)
    expect(JSON.parse(last_response.body).fetch('card')).to include('status' => 'Done')
    expect(card.refresh.status).to eq('Done')
    updated_at = card.updated_at
    post('/deliveries', { card_id: card.id }.to_json)
    expect(last_response.status).to eq(200)
    expect(card.refresh.updated_at).to eq(updated_at)
  end

  it 'rejects delivery when approval is missing' do
    card = Card.create(title: 'Autumn film', brief_ready: true, proof_ready: true, approved: false)
    post('/deliveries', { card_id: card.id }.to_json)
    expect(last_response.status).to eq(409)
    expect(card.refresh.status).to eq('Todo')
  end

  it 'rejects delivery when the brief is missing' do
    card = Card.create(title: 'Autumn film', brief_ready: false, proof_ready: true, approved: true)
    post('/deliveries', { card_id: card.id }.to_json)
    expect(last_response.status).to eq(409)
    expect(card.refresh.status).to eq('Todo')
  end

  it 'rejects delivery when the proof is missing' do
    card = Card.create(title: 'Autumn film', brief_ready: true, proof_ready: false, approved: true)
    post('/deliveries', { card_id: card.id }.to_json)
    expect(last_response.status).to eq(409)
    expect(card.refresh.status).to eq('Todo')
  end

  it 'rejects a checked job that still has a blocker' do
    card = Card.create(title: 'Autumn film', brief_ready: true, proof_ready: true, approved: true, blocker: 'Awaiting captions')
    post('/deliveries', { card_id: card.id }.to_json)
    expect(last_response.status).to eq(409)
    expect(card.refresh.status).to eq('Todo')
  end

  it 'clears an approval through PATCH without losing other checks' do
    card = Card.create(title: 'Autumn film', brief_ready: true, proof_ready: true, approved: true)
    patch("/cards/#{card.id}", { approved: false }.to_json)
    expect(last_response.status).to eq(200)
    expect(card.refresh.values).to include(brief_ready: true, proof_ready: true, approved: false)
  end

  it 'rejects an invalid delivery date without saving other changes' do
    card = Card.create(title: 'Autumn film', due_on: '2026-09-20')
    patch("/cards/#{card.id}", { due_on: '2026-02-30', brief_ready: true }.to_json)
    expect(last_response.status).to eq(422)
    expect(card.refresh.values).to include(due_on: '2026-09-20', brief_ready: false)
  end
end
