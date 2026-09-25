# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:usage_entries) do
      primary_key :id
      foreign_key :reservation_id, :water_reservations, null: false
      String :kind, null: false
      Integer :liters, null: false
      String :notes, text: true, null: false
      DateTime :created_at, null: false
    end
  end
end
