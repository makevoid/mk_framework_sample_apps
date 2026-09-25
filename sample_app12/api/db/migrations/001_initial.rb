# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :listings do
      primary_key :id
      String :title, null: false
      String :description, null: false, text: true
      String :category, null: false
      String :brand, null: false
      Integer :price_cents, null: false
      String :condition, null: false
      String :town, null: false
      String :neighborhood, null: false
      String :pickup, null: false
      String :status, null: false
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
