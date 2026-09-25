# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :places do
      primary_key :id
      String :name, null: false
      String :description, null: false, text: true
      String :category, null: false
      Float :latitude, null: false
      Float :longitude, null: false
      String :opening_notes, null: false, text: true
      String :accessibility, null: false, text: true
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
