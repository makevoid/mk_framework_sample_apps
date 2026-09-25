# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :shortage_events do
      primary_key :id
      foreign_key :turn_id, :turn_inputs, null: false
      String :node_key, null: false
      Integer :demand, null: false
      Integer :delivered, null: false
      Integer :unmet, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:turn_id, :node_key]
    end
  end
end
