# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Cards' do
  include Rack::Test::Methods

  let(:app) { Rack::Builder.parse_file(File.join(SampleApp7::ROOT, 'config.ru')) }

  before { header 'CONTENT_TYPE', 'application/json' }

  def response_data
    JSON.parse(last_response.body, symbolize_names: true)
  end

  describe "GET /cards" do
    before do
      Comment.dataset.delete
      Card.dataset.delete
    end

    let(:card1) do
      Card.create(
        title: "First Task", description: "This is the first test task", status: "Todo"
      )
    end

    let(:card2) do
      Card.create(
        title: "Second Task", description: "This is the second test task", status: "In Progress"
      )
    end

    it "returns all cards" do
      # Access cards via let
      card1
      card2

      get '/cards'

      expect(last_response.status).to eq 200

      expect(response_data.length).to eq 2

      expect(response_data[0][:id]).to eq card1.id
      expect(response_data[0][:title]).to eq "First Task"
      expect(response_data[0][:description]).to eq "This is the first test task"
      expect(response_data[0][:status]).to eq "Todo"

      expect(response_data[1][:id]).to eq card2.id
      expect(response_data[1][:title]).to eq "Second Task"
      expect(response_data[1][:description]).to eq "This is the second test task"
      expect(response_data[1][:status]).to eq "In Progress"
    end
  end

  describe "GET /cards/:id" do
    before do
      Card.dataset.delete
      Comment.dataset.delete
    end

    let(:card) do
      Card.create(
        title: "Test Card", description: "This is a test card", status: "Todo"
      )
    end

    let(:comment1) do
      Comment.create(
        card_id: card.id, content: "First comment", author: "Alice"
      )
    end

    let(:comment2) do
      Comment.create(
        card_id: card.id, content: "Second comment", author: "Bob"
      )
    end

    describe "when card exists" do
      it "returns the card with its comments" do
        card
        comment1
        comment2

        get "/cards/#{card.id}"

        expect(last_response.status).to eq 200

        expect(response_data[:card][:id]).to eq card.id
        expect(response_data[:card][:title]).to eq "Test Card"
        expect(response_data[:card][:description]).to eq "This is a test card"
        expect(response_data[:card][:status]).to eq "Todo"

        # Check comments
        expect(response_data[:comments].length).to eq 2

        expect(response_data[:comments][0][:id]).to eq comment1.id
        expect(response_data[:comments][0][:content]).to eq "First comment"
        expect(response_data[:comments][0][:author]).to eq "Alice"

        expect(response_data[:comments][1][:id]).to eq comment2.id
        expect(response_data[:comments][1][:content]).to eq "Second comment"
        expect(response_data[:comments][1][:author]).to eq "Bob"
      end
    end

    describe "when card does not exist" do
      it "returns a 404 error" do
        get "/cards/999999"

        expect(last_response.status).to eq 404
        expect(response_data[:error]).to eq "Card not found"
      end
    end
  end

  describe "POST /cards" do
    before do
      Comment.dataset.delete
      Card.dataset.delete
    end

    describe "with valid parameters" do
      it "creates a new card" do
        post '/cards', {
          title: "Test Card", description: "This is a test card", status: "Todo"
        }.to_json

        expect(last_response.status).to eq 201

        expect(response_data[:message]).to eq "Card created"
        expect(response_data[:card][:title]).to eq "Test Card"
        expect(response_data[:card][:description]).to eq "This is a test card"
        expect(response_data[:card][:status]).to eq "Todo"
      end
    end

    describe "with invalid parameters" do
      it "returns validation errors when title is missing" do
        post '/cards', {
          description: "This card has no title"
        }.to_json

        expect(last_response.status).to eq 422

        expect(response_data[:error]).to eq "Validation failed"
        expect(response_data[:details]).to have_key :title
      end

      it "returns validation errors when title is too long" do
        post '/cards', {
          title: "X" * 101, description: "This card has a title that is too long"
        }.to_json

        expect(last_response.status).to eq 422

        expect(response_data[:error]).to eq "Validation failed"
        expect(response_data[:details]).to have_key :title
      end

      it "returns validation errors when status is invalid" do
        post '/cards', {
          title: "Invalid Status Card", description: "This card has an invalid status", status: "Invalid"
        }.to_json

        expect(last_response.status).to eq 422

        expect(response_data[:error]).to eq "Validation failed"
        expect(response_data[:details]).to have_key :status
      end
    end
  end

  describe "PATCH /cards/:id" do
    before do
      Comment.dataset.delete
      Card.dataset.delete
    end

    let(:card) do
      Card.create(
        title: "Original Title", description: "Original Description", status: "Todo"
      )
    end

    describe "when card exists" do
      it "updates the card title" do
        # Access card via let
        card

        patch "/cards/#{card.id}", {
          title: "Updated Title"
        }.to_json

        expect(last_response.status).to eq 200

        expect(response_data[:message]).to eq "Card updated"
        expect(response_data[:card][:id]).to eq card.id
        expect(response_data[:card][:title]).to eq "Updated Title"
        expect(response_data[:card][:description]).to eq "Original Description"
        expect(response_data[:card][:status]).to eq "Todo"
      end

      it "updates the card description" do
        card

        patch "/cards/#{card.id}", {
          description: "Updated Description"
        }.to_json

        expect(last_response.status).to eq 200

        expect(response_data[:message]).to eq "Card updated"
        expect(response_data[:card][:id]).to eq card.id
        expect(response_data[:card][:title]).to eq "Original Title"
        expect(response_data[:card][:description]).to eq "Updated Description"
        expect(response_data[:card][:status]).to eq "Todo"
      end

      it "updates the card status" do
        card

        patch "/cards/#{card.id}", {
          status: "In Progress"
        }.to_json

        expect(last_response.status).to eq 200

        expect(response_data[:message]).to eq "Card updated"
        expect(response_data[:card][:id]).to eq card.id
        expect(response_data[:card][:title]).to eq "Original Title"
        expect(response_data[:card][:description]).to eq "Original Description"
        expect(response_data[:card][:status]).to eq "In Progress"
      end

      it "updates multiple fields at once" do
        card

        patch "/cards/#{card.id}", {
          title: "Completely Updated", description: "New Description", status: "Done"
        }.to_json

        expect(last_response.status).to eq 200

        expect(response_data[:message]).to eq "Card updated"
        expect(response_data[:card][:id]).to eq card.id
        expect(response_data[:card][:title]).to eq "Completely Updated"
        expect(response_data[:card][:description]).to eq "New Description"
        expect(response_data[:card][:status]).to eq "Done"
      end

      it "returns validation errors when title is too long" do
        card

        patch "/cards/#{card.id}", {
          title: "X" * 101
        }.to_json

        expect(last_response.status).to eq 422

        expect(response_data[:error]).to eq "Validation failed"
        expect(response_data[:details]).to have_key :title
      end

      it "returns validation errors when status is invalid" do
        card

        patch "/cards/#{card.id}", {
          status: "Invalid Status"
        }.to_json

        expect(last_response.status).to eq 422

        expect(response_data[:error]).to eq "Validation failed"
        expect(response_data[:details]).to have_key :status
      end
    end

    describe "when card does not exist" do
      it "returns a 404 error" do
        patch "/cards/999999", {
          title: "Updated Title"
        }.to_json

        expect(last_response.status).to eq 404
        expect(response_data[:error]).to eq "Card not found"
      end
    end
  end

  describe "POST /cards/:id/delete" do
    before do
      Comment.dataset.delete
      Card.dataset.delete
    end

    let(:card) do
      Card.create(
        title: "Card to Delete", description: "This card will be deleted", status: "Todo"
      )
    end

    describe "when card exists" do
      it "deletes the card" do
        # Access card via let
        card
        card_id = card.id

        post "/cards/#{card.id}/delete"

        expect(last_response.status).to eq 200

        expect(response_data[:message]).to eq "Card deleted successfully"
        expect(response_data[:card][:id]).to eq card_id
        expect(response_data[:card][:title]).to eq "Card to Delete"
        expect(response_data[:card][:description]).to eq "This card will be deleted"
        expect(response_data[:card][:status]).to eq "Todo"

        # Verify that the card was actually deleted from the database
        expect(Card[card_id]).to be_nil
      end
    end

    describe "when card does not exist" do
      it "returns a 404 error" do
        post "/cards/999999/delete"

        expect(last_response.status).to eq 404
        expect(response_data).to have_key :error
        expect(response_data[:error]).to eq "Card not found"
      end
    end
  end
end
