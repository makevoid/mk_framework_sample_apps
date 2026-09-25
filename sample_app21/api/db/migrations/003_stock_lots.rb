# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:stock_lots) do
      primary_key :id
      String :name, null: false
      foreign_key :material_id, :materials, null: false, on_delete: :restrict
      foreign_key :supplier_id, :suppliers, null: false, on_delete: :restrict
      Integer :quantity, null: false
      Integer :reserved, null: false, default: 0
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
      check { quantity >= 0 }
      check { reserved >= 0 }
      check { reserved <= quantity }
    end
  end
end
