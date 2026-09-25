# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :energy_ledger_entries do
      primary_key :id
      foreign_key :interval_id, :interval_states, null: false
      String :kind, null: false
      String :key, null: false
      String :label, null: false
      Integer :requested, null: false, default: 0
      Integer :supplied, null: false, default: 0
      Integer :delivered, null: false, default: 0
      Integer :unmet, null: false, default: 0
      String :notes, null: false, default: ''
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:interval_id, :kind, :key]
    end
  end
end
