# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :resources do
      primary_key :id
      String :name, null: false
      String :description, null: false, text: true
      String :kind, null: false
      Integer :capacity, null: false
      String :amenities, null: false, text: true
      String :image_url, null: false
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
