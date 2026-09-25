# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :products do
      primary_key :id
      String :name, null: false
      String :description, null: false, text: true
      Integer :price_cents, null: false
      String :image_url, null: false
      String :category, null: false
      Integer :stock, null: false
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
