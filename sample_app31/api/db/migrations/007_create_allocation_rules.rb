# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :allocation_rules do
      primary_key :id
      foreign_key :channel_id, :channels, null: false
      Integer :priority, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique :channel_id
    end
  end
end
