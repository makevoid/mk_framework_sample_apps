# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:operations) do
      primary_key :id
      foreign_key :work_order_id, :work_orders, null: false, on_delete: :restrict
      foreign_key :workstation_id, :workstations, null: false, on_delete: :restrict
      String :name, null: false
      Integer :position, null: false, default: 1
      String :status, null: false, default: 'pending'
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
      unique [:work_order_id, :position]
    end
  end
end
