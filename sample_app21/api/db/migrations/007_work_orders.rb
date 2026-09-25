# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:work_orders) do
      primary_key :id
      String :name, null: false
      foreign_key :product_id, :products, null: false, on_delete: :restrict
      Integer :quantity, null: false
      Date :due_on, null: false
      String :status, null: false, default: 'draft'
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
