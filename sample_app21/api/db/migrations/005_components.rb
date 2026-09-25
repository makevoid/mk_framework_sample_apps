# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:components) do
      primary_key :id
      foreign_key :product_id, :products, null: false, on_delete: :restrict
      foreign_key :material_id, :materials, null: false, on_delete: :restrict
      Integer :quantity, null: false, default: 1
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
      unique [:product_id, :material_id]
    end
  end
end
