# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:shipments) do
      primary_key :id
      foreign_key :work_order_id, :work_orders, null: false, on_delete: :restrict
      String :name, null: false
      Integer :quantity, null: false
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
      unique :work_order_id
    end
  end
end
