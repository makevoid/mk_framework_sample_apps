# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:materials) do
      primary_key :id
      String :name, null: false
      String :sku, null: false
      String :unit, null: false, default: 'pieces'
      Integer :reorder_point, null: false, default: 10
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
      unique :sku
    end
  end
end
