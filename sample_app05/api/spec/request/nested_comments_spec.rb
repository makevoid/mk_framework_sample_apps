# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Nested comments and persistence boundaries' do
  include Rack::Test::Methods

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp5::ROOT, 'config.ru')) }

  before { header 'CONTENT_TYPE', 'application/json' }

  def response_data
    JSON.parse(last_response.body, symbolize_names: true)
  end

  before do
    Comment.dataset.delete
    Card.dataset.delete
    @parent = Card.create(title: 'Owner')
    @other = Card.create(title: 'Other')
    @comment = Comment.create(card_id: @parent.id, content: 'Original')
  end

  def nested(parent = @parent)
    "/cards/#{parent.id}/comments/#{@comment.id}"
  end

  it 'shows a member through its URL parent' do
    get nested
    expect(last_response.status).to eq(200)
    expect(response_data).to include(id: @comment.id, card_id: @parent.id, content: 'Original')
  end

  it 'updates a member through its URL parent with PATCH' do
    patch nested, { content: 'Updated' }.to_json
    expect(last_response.status).to eq(200)
    expect(@comment.refresh.content).to eq('Updated')
    payload = response_data.fetch(:comment)
    expect(payload).to include(id: @comment.id, card_id: @parent.id, content: 'Updated')
    get nested
    expect(response_data).to eq(payload)
  end

  it 'deletes a member through its URL parent with DELETE' do
    delete nested
    expect(last_response.status).to eq(200)
    expect(response_data.fetch(:comment)).to include(id: @comment.id, content: 'Original')
    expect(Comment[@comment.id]).to be_nil
  end

  it 'rejects a wrong-parent GET' do
    get nested(@other)
    expect(last_response.status).to eq(404)
    expect(@comment.refresh.content).to eq('Original')
  end

  it 'rejects a wrong-parent PATCH without changing the record' do
    patch nested(@other), { content: 'Unauthorized change' }.to_json
    expect(last_response.status).to eq(404)
    expect(@comment.refresh.content).to eq('Original')
  end

  it 'rejects a wrong-parent PUT without changing the record' do
    put nested(@other), { content: 'Unauthorized change' }.to_json
    expect(last_response.status).to eq(404)
    expect(@comment.refresh.content).to eq('Original')
  end

  it 'rejects a wrong-parent DELETE without deleting the record' do
    delete nested(@other)
    expect(last_response.status).to eq(404)
    expect(@comment.refresh.content).to eq('Original')
  end

  it 'rejects a wrong-parent legacy POST update without changing the record' do
    post nested(@other), { content: 'Unauthorized change' }.to_json
    expect(last_response.status).to eq(404)
    expect(@comment.refresh.content).to eq('Original')
  end

  it 'rejects a wrong-parent legacy POST delete without deleting the record' do
    post "#{nested(@other)}/delete"
    expect(last_response.status).to eq(404)
    expect(@comment.refresh.content).to eq('Original')
  end

  it 'uses the URL parent even when query and body try to supply another parent' do
    post "/cards/#{@parent.id}/comments?card_id=#{@other.id}", { card_id: @other.id, content: 'Safe' }.to_json
    expect(last_response.status).to eq(201)
    expect(response_data[:comment][:card_id]).to eq(@parent.id)
  end

  it 'saves a new comment once and returns 422 without inserting invalid data' do
    calls = 0
    allow_any_instance_of(Comment).to receive(:save).and_wrap_original do |original, *args|
      calls += 1
      original.call(*args)
    end
    post "/cards/#{@parent.id}/comments", { content: 'Once' }.to_json
    expect(last_response.status).to eq(201)
    expect(calls).to eq(1)
    expect { post "/cards/#{@parent.id}/comments", { author: 'No content' }.to_json }.not_to change(Comment, :count)
    expect(last_response.status).to eq(422)
    expect(last_response.content_type).to eq('application/json')
  end

  it 'runs parent destroy hooks and enforces cascading foreign keys' do
    expect_any_instance_of(Card).to receive(:before_destroy).once.and_call_original
    delete "/cards/#{@parent.id}"
    expect(last_response.status).to eq(200)
    expect(Comment[@comment.id]).to be_nil
    expect { Comment.create(card_id: @parent.id, content: 'Orphan') }.to raise_error(Sequel::ForeignKeyConstraintViolation)
  end

  it 'returns 422 and leaves the stored comment unchanged when an update is invalid' do
    patch nested, { content: '' }.to_json

    expect(last_response.status).to eq(422)
    expect(response_data[:details]).to have_key(:content)
    expect(@comment.refresh.content).to eq('Original')
  end

  it 'returns 409 and preserves the card when a destroy hook rejects deletion' do
    allow_any_instance_of(Card).to receive(:before_destroy) { raise Sequel::HookFailed, 'Private reason' }

    delete "/cards/#{@parent.id}"

    expect(last_response.status).to eq(409)
    expect(response_data[:error]).to eq('Resource could not be deleted')
    expect(Card[@parent.id]).not_to be_nil
    expect(Comment[@comment.id]).not_to be_nil
  end

  it 'returns 409 for a conflicting write without exposing database details' do
    allow_any_instance_of(Comment).to receive(:save).and_raise(Sequel::ForeignKeyConstraintViolation, 'Private SQL')

    expect { post "/cards/#{@parent.id}/comments", { content: 'Reply' }.to_json }.not_to change(Comment, :count)
    expect(last_response.status).to eq(409)
    expect(response_data[:error]).to eq('Conflict')
    expect(last_response.body).not_to include('Private SQL')
  end

  it 'returns a sanitized 500 for an unexpected database failure' do
    allow_any_instance_of(Comment).to receive(:save).and_raise(Sequel::DatabaseError, 'Private SQL')

    patch nested, { content: 'Changed' }.to_json

    expect(last_response.status).to eq(500)
    expect(response_data[:error]).to eq('Server error')
    expect(last_response.body).not_to include('Private SQL')
    expect(@comment.refresh.content).to eq('Original')
  end

  it 'reports a missing URL parent for GET' do
    get "/cards/999999/comments/#{@comment.id}"
    expect(last_response.status).to eq(404)
    expect(response_data[:error]).to eq('Card not found')
  end

  it 'reports a missing URL parent for PATCH without changing the record' do
    patch "/cards/999999/comments/#{@comment.id}", { content: 'Changed' }.to_json
    expect(last_response.status).to eq(404)
    expect(response_data[:error]).to eq('Card not found')
    expect(@comment.refresh.content).to eq('Original')
  end

  it 'reports a missing URL parent for DELETE without deleting the record' do
    delete "/cards/999999/comments/#{@comment.id}"
    expect(last_response.status).to eq(404)
    expect(response_data[:error]).to eq('Card not found')
    expect(@comment.refresh.content).to eq('Original')
  end

  it 'updates timestamps and limits nested collections' do
    old = Time.now - 3600
    @comment.update(updated_at: old)
    Comment.create(card_id: @parent.id, content: 'Second')
    get "/cards/#{@parent.id}/comments", limit: 1
    expect(response_data.length).to eq(1)
    patch nested, { content: 'Changed' }.to_json
    expect(last_response.status).to eq(200)
    expect(@comment.refresh.updated_at).to be > old
  end

  it 'does not expose a parentless GET collection' do
    get '/comments'
    expect(last_response.status).to eq(404)
  end

  it 'does not expose parentless POST creation' do
    post '/comments', { content: 'No parent' }.to_json
    expect(last_response.status).to eq(404)
  end

  it 'paginates embedded comments in ID order' do
    second = Comment.create(card_id: @parent.id, content: 'Second')
    Comment.create(card_id: @parent.id, content: 'Third')
    get "/cards/#{@parent.id}", limit: 1, offset: 1
    expect(last_response.status).to eq(200)
    expect(response_data.fetch(:comments).map { |comment| comment.fetch(:id) }).to eq([second.id])
  end

  it 'paginates the nested collection without including another card comments' do
    second = Comment.create(card_id: @parent.id, content: 'Second')
    Comment.create(card_id: @other.id, content: 'Other')
    get "/cards/#{@parent.id}/comments", limit: 1, offset: 1
    expect(last_response.status).to eq(200)
    expect(response_data.map { |comment| comment.fetch(:id) }).to eq([second.id])
  end

  it 'deletes through the nested legacy POST route' do
    post "#{nested}/delete"
    expect(last_response.status).to eq(200)
    expect(response_data.fetch(:comment)).to include(id: @comment.id, content: 'Original')
    expect(Comment[@comment.id]).to be_nil
  end
end
