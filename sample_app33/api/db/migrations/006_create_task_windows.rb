# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :task_windows do
      primary_key :id
      foreign_key :load_id, :loads, null: false
      Integer :earliest, null: false
      Integer :latest, null: false
      Integer :scheduled_start, null: false
      Integer :energy_units, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique :load_id
    end
  end
end
