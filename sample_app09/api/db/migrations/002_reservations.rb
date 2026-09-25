# frozen_string_literal: true

Sequel.migration do
  change do
    alter_table(:vehicles) { add_column :availability, String, null: false, default: 'available' }
    create_table :reservations do
      primary_key :id
      foreign_key :vehicle_id, :vehicles, null: false, unique: true, on_delete: :restrict
      String :reference, null: false, unique: true
      String :name, null: false
      String :email, null: false
      String :phone, null: false
      DateTime :created_at, null: false
    end
  end
end
