# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :simulation_runs do
      primary_key :id
      foreign_key :neighborhood_id, :neighborhoods, null: false
      foreign_key :revision_id, :scenario_revisions, null: false
      String :title, null: false
      String :manifest, null: false
      String :fingerprint, null: false
      Integer :interval, null: false, default: 0
      String :status, null: false, default: 'running'
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
