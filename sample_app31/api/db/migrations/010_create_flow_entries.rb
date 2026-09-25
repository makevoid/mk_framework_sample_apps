# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :flow_entries do
      primary_key :id
      foreign_key :turn_id, :turn_inputs, null: false
      Integer :channel_id, null: false
      Integer :sent, null: false
      Integer :received, null: false
      Integer :lost, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:turn_id, :channel_id]
    end
  end
end
