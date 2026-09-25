# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Comments' do
  include Rack::Test::Methods

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp4::ROOT, 'config.ru')) }

  before { header 'CONTENT_TYPE', 'application/json' }

  def response_data
    JSON.parse(last_response.body, symbolize_names: true)
  end

  before do
    # Clean up the database
    Comment.dataset.delete
    Post.dataset.delete

    # Create a test post
    @post = Post.create(
      title: "Test Post", description: "This is a test post for comments"
    )
  end

  describe "GET /posts/:post_id/comments" do
    before do
      # Add some comments to the post
      @comment1 = Comment.create(
        post_id: @post.id, content: "First comment", author: "Alice"
      )

      @comment2 = Comment.create(
        post_id: @post.id, content: "Second comment", author: "Bob"
      )

      other = Post.create(title: 'Another post')
      Comment.create(post_id: other.id, content: 'Comment on another post', author: 'Charlie')
    end

    it "returns all comments for a post" do
      get "/posts/#{@post.id}/comments"

      expect(last_response.status).to eq 200
      expect(response_data.length).to eq 2

      expect(response_data[0][:id]).to eq @comment1.id
      expect(response_data[0][:content]).to eq "First comment"
      expect(response_data[0][:author]).to eq "Alice"

      expect(response_data[1][:id]).to eq @comment2.id
      expect(response_data[1][:content]).to eq "Second comment"
      expect(response_data[1][:author]).to eq "Bob"
    end

    it "returns a 404 error for a non-existent post" do
      get "/posts/999999/comments"

      expect(last_response.status).to eq 404
      expect(response_data[:error]).to eq "Post not found"
    end
  end

  describe "GET /comments/:id" do
    before do
      @comment = Comment.create(
        post_id: @post.id, content: "Test comment", author: "Alice"
      )
    end

    it "returns the comment" do
      get "/comments/#{@comment.id}"

      expect(last_response.status).to eq 200
      expect(response_data[:id]).to eq @comment.id
      expect(response_data[:content]).to eq "Test comment"
      expect(response_data[:author]).to eq "Alice"
      expect(response_data[:post_id]).to eq @post.id
    end

    it "returns a 404 error for a non-existent comment" do
      get "/comments/999999"

      expect(last_response.status).to eq 404
      expect(response_data[:error]).to eq "Comment not found"
    end
  end

  describe "POST /posts/:post_id/comments" do
    it "creates a new comment" do
      post "/posts/#{@post.id}/comments", {
        content: "New comment", author: "Alice"
      }.to_json

      expect(last_response.status).to eq 201
      expect(response_data[:message]).to eq "Comment created"
      expect(response_data[:comment][:content]).to eq "New comment"
      expect(response_data[:comment][:author]).to eq "Alice"
      expect(response_data[:comment][:post_id]).to eq @post.id
    end

    it "creates a comment without an author" do
      post "/posts/#{@post.id}/comments", {
        content: "Anonymous comment"
      }.to_json

      expect(last_response.status).to eq 201
      expect(response_data[:message]).to eq "Comment created"
      expect(response_data[:comment][:content]).to eq "Anonymous comment"
      expect(response_data[:comment][:author]).to be_nil
    end

    it "returns validation errors when content is missing" do
      post "/posts/#{@post.id}/comments", {
        author: "Alice"
      }.to_json

      expect(last_response.status).to eq 422
      expect(response_data[:error]).to eq "Validation failed"
      expect(response_data[:details]).to have_key :content
    end

    it "returns a 404 error for a non-existent post" do
      post "/posts/999999/comments", {
        content: "Comment on non-existent post", author: "Alice"
      }.to_json

      expect(last_response.status).to eq 404
      expect(response_data[:error]).to eq "Post not found"
    end
  end

  describe "PATCH /comments/:id" do
    before do
      @comment = Comment.create(
        post_id: @post.id, content: "Original content", author: "Original author"
      )
    end

    it "updates the comment content" do
      patch "/comments/#{@comment.id}", {
        content: "Updated content"
      }.to_json

      expect(last_response.status).to eq 200
      expect(response_data[:message]).to eq "Comment updated"
      expect(response_data[:comment][:id]).to eq @comment.id
      expect(response_data[:comment][:content]).to eq "Updated content"
      expect(response_data[:comment][:author]).to eq "Original author"
    end

    it "updates the comment author" do
      patch "/comments/#{@comment.id}", {
        author: "Updated author"
      }.to_json

      expect(last_response.status).to eq 200
      expect(response_data[:message]).to eq "Comment updated"
      expect(response_data[:comment][:id]).to eq @comment.id
      expect(response_data[:comment][:content]).to eq "Original content"
      expect(response_data[:comment][:author]).to eq "Updated author"
    end

    it "updates multiple fields at once" do
      patch "/comments/#{@comment.id}", {
        content: "Completely updated", author: "New author"
      }.to_json

      expect(last_response.status).to eq 200
      expect(response_data[:message]).to eq "Comment updated"
      expect(response_data[:comment][:id]).to eq @comment.id
      expect(response_data[:comment][:content]).to eq "Completely updated"
      expect(response_data[:comment][:author]).to eq "New author"
    end

    it "returns a 404 error for a non-existent comment" do
      post "/comments/999999", {
        content: "Updated content"
      }.to_json

      expect(last_response.status).to eq 404
      expect(response_data[:error]).to eq "Comment not found"
    end
  end

  describe "POST /comments/:id/delete" do
    before do
      @comment = Comment.create(
        post_id: @post.id, content: "Comment to delete", author: "Alice"
      )
    end

    it "deletes the comment" do
      post "/comments/#{@comment.id}/delete"

      expect(last_response.status).to eq 200
      expect(response_data[:message]).to eq "Comment deleted successfully"
      expect(response_data[:comment][:id]).to eq @comment.id
      expect(response_data[:comment][:content]).to eq "Comment to delete"
      expect(response_data[:comment][:author]).to eq "Alice"

      # Verify that the comment was actually deleted from the database
      expect(Comment[@comment.id]).to be_nil
    end

    it "returns a 404 error for a non-existent comment" do
      post "/comments/999999/delete"

      expect(last_response.status).to eq 404

      expect(response_data).to have_key :error
      expect(response_data[:error]).to eq "Comment not found"
    end
  end
end
