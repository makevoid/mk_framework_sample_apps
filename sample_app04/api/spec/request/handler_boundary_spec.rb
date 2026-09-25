# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Controller and handler data boundary' do
  include Rack::Test::Methods

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp4::ROOT, 'config.ru')) }

  before do
    header 'CONTENT_TYPE', 'application/json'
    Comment.dataset.delete
    Post.dataset.delete
    @post = Post.create(title: 'Post')
    @comment = Comment.create(post_id: @post.id, content: 'Reply')
  end

  def expect_plain_data(value)
    case value
    when Hash
      value.each_value { |item| expect_plain_data(item) }
    when Array
      value.each { |item| expect_plain_data(item) }
    else
      expect(value).not_to be_a(Sequel::Model)
      expect(value).not_to be_a(Sequel::Dataset)
    end
  end

  def intercept_handler(handler)
    allow_any_instance_of(handler).to receive(:execute).and_wrap_original do |original, request|
      data = original.receiver.model
      expect(data.is_a?(Hash) || data.is_a?(Array)).to eq(true)
      expect_plain_data(data)
      execute_without_queries(original, request)
    end
  end

  def execute_without_queries(original, request)
    sql = StringIO.new
    logger = Logger.new(sql)
    DB.loggers << logger
    result = original.call(request)
    expect(sql.string).to eq('')
    @handled = true
    result
  ensure
    DB.loggers.delete(logger)
  end

  it 'passes raw data without handler SQL via GET /posts' do
    @handled = false
    intercept_handler(PostsIndexHandler)
    get("/posts", comments: '1')
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via POST /posts' do
    @handled = false
    intercept_handler(PostsCreateHandler)
    post("/posts", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(201)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via GET /posts/:id' do
    @handled = false
    intercept_handler(PostsShowHandler)
    get("/posts/#{@post.id}", comments: '1')
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via PATCH /posts/:id' do
    @handled = false
    intercept_handler(PostsUpdateHandler)
    patch("/posts/#{@post.id}", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via PUT /posts/:id' do
    @handled = false
    intercept_handler(PostsUpdateHandler)
    put("/posts/#{@post.id}", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via POST /posts/:id' do
    @handled = false
    intercept_handler(PostsUpdateHandler)
    post("/posts/#{@post.id}", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via DELETE /posts/:id' do
    @handled = false
    intercept_handler(PostsDeleteHandler)
    delete("/posts/#{@post.id}")
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via POST /posts/:id/delete' do
    @handled = false
    intercept_handler(PostsDeleteHandler)
    post("/posts/#{@post.id}/delete", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via GET /posts/:post_id/comments' do
    @handled = false
    intercept_handler(CommentsIndexHandler)
    get("/posts/#{@post.id}/comments", comments: '1')
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via POST /posts/:post_id/comments' do
    @handled = false
    intercept_handler(CommentsCreateHandler)
    post("/posts/#{@post.id}/comments", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(201)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via GET /posts/:post_id/comments/:id' do
    @handled = false
    intercept_handler(CommentsShowHandler)
    get("/posts/#{@post.id}/comments/#{@comment.id}", comments: '1')
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via PATCH /posts/:post_id/comments/:id' do
    @handled = false
    intercept_handler(CommentsUpdateHandler)
    patch("/posts/#{@post.id}/comments/#{@comment.id}", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via PUT /posts/:post_id/comments/:id' do
    @handled = false
    intercept_handler(CommentsUpdateHandler)
    put("/posts/#{@post.id}/comments/#{@comment.id}", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via POST /posts/:post_id/comments/:id' do
    @handled = false
    intercept_handler(CommentsUpdateHandler)
    post("/posts/#{@post.id}/comments/#{@comment.id}", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via DELETE /posts/:post_id/comments/:id' do
    @handled = false
    intercept_handler(CommentsDeleteHandler)
    delete("/posts/#{@post.id}/comments/#{@comment.id}")
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via POST /posts/:post_id/comments/:id/delete' do
    @handled = false
    intercept_handler(CommentsDeleteHandler)
    post("/posts/#{@post.id}/comments/#{@comment.id}/delete", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via GET /comments/:id' do
    @handled = false
    intercept_handler(CommentsShowHandler)
    get("/comments/#{@comment.id}", comments: '1')
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via PATCH /comments/:id' do
    @handled = false
    intercept_handler(CommentsUpdateHandler)
    patch("/comments/#{@comment.id}", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via PUT /comments/:id' do
    @handled = false
    intercept_handler(CommentsUpdateHandler)
    put("/comments/#{@comment.id}", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via POST /comments/:id' do
    @handled = false
    intercept_handler(CommentsUpdateHandler)
    post("/comments/#{@comment.id}", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via DELETE /comments/:id' do
    @handled = false
    intercept_handler(CommentsDeleteHandler)
    delete("/comments/#{@comment.id}")
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'passes raw data without handler SQL via POST /comments/:id/delete' do
    @handled = false
    intercept_handler(CommentsDeleteHandler)
    post("/comments/#{@comment.id}/delete", { title: 'Changed', content: 'Changed' }.to_json)
    expect(last_response.status).to eq(200)
    expect(@handled).to eq(true)
  end

  it 'filters a raw post list and nested comments without reading request parameters' do
    data = [{ id: 1, title: 'Post', internal_note: 'private', comments: [
      { id: 2, post_id: 1, content: 'Reply', moderation_note: 'private' }
    ] }]

    response = PostsIndexHandler.new(data).execute(nil)

    expect(response).to eq([{ id: 1, title: 'Post', comments: [{ id: 2, post_id: 1, content: 'Reply' }] }])
    expect(data.first).to have_key(:internal_note)
    expect(data.first[:comments].first).to have_key(:moderation_note)
  end

  it 'formats raw posts without adding an unrequested comments array' do
    expect(PostsIndexHandler.new([{ id: 1, title: 'Post' }]).execute(nil)).to eq([{ id: 1, title: 'Post' }])
  end
end
