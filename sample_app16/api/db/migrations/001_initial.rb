# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :events do
      primary_key :id
      String :title, null: false
      String :description, null: false, text: true
      String :venue, null: false
      String :image_url, null: false
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
