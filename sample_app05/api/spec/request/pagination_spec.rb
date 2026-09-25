# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Ordered card pagination' do
  include Rack::Test::Methods

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp5::ROOT, 'config.ru')) }

  before do
    Comment.dataset.delete
    Card.dataset.delete
  end

  it 'returns the requested page in ID order' do
    now = Time.now
    Card.dataset.insert(id: 30, title: 'Third', created_at: now, updated_at: now)
    second = Card.dataset.insert(id: 20, title: 'Second', created_at: now, updated_at: now)
    Card.dataset.insert(id: 10, title: 'First', created_at: now, updated_at: now)
    get '/cards', limit: 1, offset: 1
    expect(last_response.status).to eq(200)
    expect(JSON.parse(last_response.body).map { |card| card.fetch('id') }).to eq([second])
  end

  it 'rejects a zero limit' do
    get '/cards', limit: 0
    expect(last_response.status).to eq(400)
  end

  it 'rejects an excessive limit' do
    get '/cards', limit: 101
    expect(last_response.status).to eq(400)
  end

  it 'rejects a negative offset' do
    get '/cards', offset: -1
    expect(last_response.status).to eq(400)
  end

  it 'rejects an excessive offset' do
    get '/cards', offset: 10_001
    expect(last_response.status).to eq(400)
  end
end
