# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :storage_states do
      primary_key :id
      foreign_key :turn_id, :turn_inputs, null: false
      String :node_key, null: false
      Integer :opening, null: false
      Integer :closing, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:turn_id, :node_key]
    end
  end
end
