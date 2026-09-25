# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:reservations) do
      primary_key :id
      foreign_key :work_order_id, :work_orders, null: false, on_delete: :restrict
      foreign_key :stock_lot_id, :stock_lots, null: false, on_delete: :restrict
      Integer :quantity, null: false
      String :status, null: false, default: 'reserved'
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
