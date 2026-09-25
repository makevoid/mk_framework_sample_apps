# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :recipes do
      primary_key :id
      String :title, null: false
      String :description, null: false, text: true
      Integer :servings, null: false
      Integer :prep_minutes, null: false
      String :image_url, null: false
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
