# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :battery_schedules do
      primary_key :id
      foreign_key :revision_id, :scenario_revisions, null: false
      Integer :interval, null: false
      String :mode, null: false
      Integer :units, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:revision_id, :interval]
    end
  end
end
