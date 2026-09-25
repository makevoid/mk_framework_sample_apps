# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :dispatch_policies do
      primary_key :id
      foreign_key :revision_id, :scenario_revisions, null: false
      Integer :minimum_reserve, null: false, default: 0
      String :notes, null: false, default: ''
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique :revision_id
    end
  end
end
