# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:production_runs) do
      primary_key :id
      foreign_key :work_order_id, :work_orders, null: false, on_delete: :restrict
      foreign_key :operation_id, :operations, null: false, on_delete: :restrict
      Integer :quantity, null: false
      String :notes, null: false, default: ''
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
      unique :operation_id
    end
  end
end
