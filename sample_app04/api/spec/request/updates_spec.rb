# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Partial updates and retained POST routes' do
  include Rack::Test::Methods

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp4::ROOT, 'config.ru')) }

  before do
    header 'CONTENT_TYPE', 'application/json'
    Comment.dataset.delete
    Post.dataset.delete
    @post = Post.create(title: 'Original', description: 'Keep me')
    @comment = Comment.create(post_id: @post.id, content: 'Original', author: 'Alice')
  end

  it 'persists permitted post fields with PUT and preserves omitted fields' do
    put("/posts/#{@post.id}", { title: 'Updated', id: 999 }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('post')
    expect(payload).to include('id' => @post.id, 'title' => 'Updated', 'description' => 'Keep me')
    get("/posts/#{@post.id}")
    expect(JSON.parse(last_response.body).fetch('post')).to eq(payload)

    put("/posts/#{@post.id}", { title: [] }.to_json)
    expect(last_response.status).to eq(400)
    get("/posts/#{@post.id}")
    expect(JSON.parse(last_response.body).fetch('post')).to eq(payload)
  end

  it 'persists a partial post update through legacy POST' do
    post("/posts/#{@post.id}", { title: 'Updated' }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('post')
    expect(payload).to include('id' => @post.id, 'title' => 'Updated', 'description' => 'Keep me')
    get("/posts/#{@post.id}")
    expect(JSON.parse(last_response.body).fetch('post')).to eq(payload)
  end

  it 'persists a nested comment PUT without allowing a parent or ID change' do
    other = Post.create(title: 'Other')
    put("/posts/#{@post.id}/comments/#{@comment.id}", { content: 'Updated', post_id: other.id, id: 999 }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('comment')
    expect(payload).to include('id' => @comment.id, 'post_id' => @post.id, 'content' => 'Updated', 'author' => 'Alice')
    get("/posts/#{@post.id}/comments/#{@comment.id}")
    expect(JSON.parse(last_response.body)).to eq(payload)

    put("/posts/#{@post.id}/comments/#{@comment.id}", { content: [] }.to_json)
    expect(last_response.status).to eq(400)
    get("/posts/#{@post.id}/comments/#{@comment.id}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'persists a nested comment update through legacy POST' do
    post("/posts/#{@post.id}/comments/#{@comment.id}", { content: 'Updated' }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('comment')
    expect(payload).to include('post_id' => @post.id, 'content' => 'Updated', 'author' => 'Alice')
    get("/posts/#{@post.id}/comments/#{@comment.id}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'persists a partial comment update through the shallow PUT route' do
    put("/comments/#{@comment.id}", { author: nil }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('comment')
    expect(payload).to include('post_id' => @post.id, 'content' => 'Original', 'author' => nil)
    get("/comments/#{@comment.id}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end

  it 'persists a partial comment update through the shallow legacy POST route' do
    post("/comments/#{@comment.id}", { content: 'Updated' }.to_json)
    expect(last_response.status).to eq(200)
    payload = JSON.parse(last_response.body).fetch('comment')
    expect(payload).to include('post_id' => @post.id, 'content' => 'Updated', 'author' => 'Alice')
    get("/comments/#{@comment.id}")
    expect(JSON.parse(last_response.body)).to eq(payload)
  end
end
