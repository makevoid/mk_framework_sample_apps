# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :generators do
      primary_key :id
      foreign_key :revision_id, :scenario_revisions, null: false
      String :key, null: false
      String :name, null: false
      String :kind, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:revision_id, :key]
    end
  end
end
