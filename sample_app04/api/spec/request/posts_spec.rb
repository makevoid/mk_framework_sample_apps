# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Posts' do
  include Rack::Test::Methods

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp4::ROOT, 'config.ru')) }

  before { header 'CONTENT_TYPE', 'application/json' }

  def response_data
    JSON.parse(last_response.body, symbolize_names: true)
  end

  describe "GET /posts" do
    before do
      Comment.dataset.delete
      Post.dataset.delete

      @post1 = Post.create(
        title: "First Post", description: "This is the first test blog post"
      )

      @post2 = Post.create(
        title: "Second Post", description: "This is the second test blog post"
      )
    end

    it "returns all posts" do
      get '/posts'

      expect(last_response.status).to eq 200

      expect(response_data.length).to eq 2

      expect(response_data[0][:id]).to eq @post1.id
      expect(response_data[0][:title]).to eq "First Post"
      expect(response_data[0][:description]).to eq "This is the first test blog post"

      expect(response_data[1][:id]).to eq @post2.id
      expect(response_data[1][:title]).to eq "Second Post"
      expect(response_data[1][:description]).to eq "This is the second test blog post"
      expect(response_data).to all(satisfy { |post| !post.key?(:comments) })
    end

    it 'includes comments only when requested, with empty arrays for posts without comments' do
      comment = Comment.create(post_id: @post1.id, content: 'A reply', author: 'Alice')

      get '/posts', comments: '1'

      expect(last_response.status).to eq(200)
      expect(response_data[0][:comments]).to contain_exactly(
        id: comment.id, post_id: @post1.id, content: 'A reply', author: 'Alice', created_at: comment.created_at.to_s, updated_at: comment.updated_at.to_s
      )
      expect(response_data[1][:comments]).to eq([])

      get '/posts', comments: '0'
      expect(response_data).to all(satisfy { |post| !post.key?(:comments) })
    end

    it 'paginates posts while including all comments belonging to the selected posts' do
      Comment.create(post_id: @post1.id, content: 'Excluded post')
      comments = 2.times.map { |i| Comment.create(post_id: @post2.id, content: "Reply #{i}") }

      get '/posts', comments: '1', limit: '1', offset: '1'

      expect(last_response.status).to eq(200)
      expect(response_data.map { |post| post[:id] }).to eq([@post2.id])
      expect(response_data[0][:comments].map { |comment| comment[:id] }).to match_array(comments.map(&:id))
    end

    it 'loads the posts and their comments in two queries' do
      [@post1, @post2].each { |post| Comment.create(post_id: post.id, content: 'Reply') }
      sql = StringIO.new
      logger = Logger.new(sql)
      DB.loggers << logger

      get '/posts', comments: '1'

      expect(last_response.status).to eq(200)
      expect(sql.string.lines.grep(/SELECT /).length).to eq(2)
    ensure
      DB.loggers.delete(logger)
    end

    it 'returns an empty list when no posts match the page' do
      get '/posts', comments: '1', offset: '2'

      expect(last_response.status).to eq(200)
      expect(response_data).to eq([])
    end

    it 'rejects invalid pagination when including comments' do
      get '/posts', comments: '1', limit: '0'

      expect(last_response.status).to eq(400)
    end
  end

  describe "GET /posts/:id" do
    before do
      Post.dataset.delete
      Comment.dataset.delete

      @post = Post.create(
        title: "Test Post", description: "This is a test blog post"
      )

      @comment1 = Comment.create(
        post_id: @post.id, content: "First comment", author: "Alice"
      )

      @comment2 = Comment.create(
        post_id: @post.id, content: "Second comment", author: "Bob"
      )
    end

    describe "when post exists" do
      it "returns the post with its comments" do
        get "/posts/#{@post.id}"

        expect(last_response.status).to eq 200

        # Check post data
        expect(response_data[:post][:id]).to eq @post.id
        expect(response_data[:post][:title]).to eq "Test Post"
        expect(response_data[:post][:description]).to eq "This is a test blog post"

        # Check comments
        expect(response_data[:comments].length).to eq 2

        expect(response_data[:comments][0][:id]).to eq @comment1.id
        expect(response_data[:comments][0][:content]).to eq "First comment"
        expect(response_data[:comments][0][:author]).to eq "Alice"

        expect(response_data[:comments][1][:id]).to eq @comment2.id
        expect(response_data[:comments][1][:content]).to eq "Second comment"
        expect(response_data[:comments][1][:author]).to eq "Bob"
      end
    end

    describe "when post does not exist" do
      it "returns a 404 error" do
        get "/posts/999999"

        expect(last_response.status).to eq 404
        expect(response_data[:error]).to eq "Post not found"
      end
    end
  end

  describe "POST /posts" do
    before do
      Comment.dataset.delete
      Post.dataset.delete
    end
    describe "with valid parameters" do
      it "creates a new post" do
        post '/posts', {
          title: "Test Post", description: "This is a test blog post"
        }.to_json

        expect(last_response.status).to eq 201

        expect(response_data[:message]).to eq "Post created"
        expect(response_data[:post][:title]).to eq "Test Post"
        expect(response_data[:post][:description]).to eq "This is a test blog post"
      end
    end

    describe "with invalid parameters" do
      it "returns validation errors when title is missing" do
        post '/posts', {
          description: "This post has no title"
        }.to_json

        expect(last_response.status).to eq 422

        expect(response_data[:error]).to eq "Validation failed"
        expect(response_data[:details]).to have_key :title
      end

      it "returns validation errors when title is too long" do
        post '/posts', {
          title: "X" * 101, description: "This post has a title that is too long"
        }.to_json

        expect(last_response.status).to eq 422

        expect(response_data[:error]).to eq "Validation failed"
        expect(response_data[:details]).to have_key :title
      end
    end
  end

  describe "PATCH /posts/:id" do
    before do
      Comment.dataset.delete
      Post.dataset.delete

      @post = Post.create(
        title: "Original Title", description: "Original Description"
      )
    end

    describe "when post exists" do
      it "updates the post title" do
        patch "/posts/#{@post.id}", {
          title: "Updated Title"
        }.to_json

        expect(last_response.status).to eq 200

        expect(response_data[:message]).to eq "Post updated"
        expect(response_data[:post][:id]).to eq @post.id
        expect(response_data[:post][:title]).to eq "Updated Title"
        expect(response_data[:post][:description]).to eq "Original Description"
      end

      it "updates the post description" do
        patch "/posts/#{@post.id}", {
          description: "Updated Description"
        }.to_json

        expect(last_response.status).to eq 200

        expect(response_data[:message]).to eq "Post updated"
        expect(response_data[:post][:id]).to eq @post.id
        expect(response_data[:post][:title]).to eq "Original Title"
        expect(response_data[:post][:description]).to eq "Updated Description"
      end

      it "updates multiple fields at once" do
        patch "/posts/#{@post.id}", {
          title: "Completely Updated", description: "New Description"
        }.to_json

        expect(last_response.status).to eq 200

        expect(response_data[:message]).to eq "Post updated"
        expect(response_data[:post][:id]).to eq @post.id
        expect(response_data[:post][:title]).to eq "Completely Updated"
        expect(response_data[:post][:description]).to eq "New Description"
      end

      it "returns validation errors when title is too long" do
        patch "/posts/#{@post.id}", {
          title: "X" * 101
        }.to_json

        expect(last_response.status).to eq 422

        expect(response_data[:error]).to eq "Validation failed"
        expect(response_data[:details]).to have_key :title
      end
    end

    describe "when post does not exist" do
      it "returns a 404 error" do
        post "/posts/999999", {
          title: "Updated Title"
        }.to_json

        expect(last_response.status).to eq 404
        expect(response_data[:error]).to eq "Post not found"
      end
    end
  end

  describe "POST /posts/:id/delete" do
    before do
      Comment.dataset.delete
      Post.dataset.delete

      @post = Post.create(
        title: "Post to Delete", description: "This post will be deleted"
      )
    end

    describe "when post exists" do
      it "deletes the post" do
        post "/posts/#{@post.id}/delete"

        expect(last_response.status).to eq 200

        expect(response_data[:message]).to eq "Post deleted successfully"
        expect(response_data[:post][:id]).to eq @post.id
        expect(response_data[:post][:title]).to eq "Post to Delete"
        expect(response_data[:post][:description]).to eq "This post will be deleted"

        # Verify that the post was actually deleted from the database
        expect(Post[@post.id]).to be_nil
      end
    end

    describe "when post does not exist" do
      it "returns a 404 error" do
        post "/posts/999999/delete"

        expect(last_response.status).to eq 404
        expect(response_data).to have_key :error
        expect(response_data[:error]).to eq "Post not found"
      end
    end
  end
end
