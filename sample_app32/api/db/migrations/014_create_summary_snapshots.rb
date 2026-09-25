# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :summary_snapshots do
      primary_key :id
      foreign_key :project_id, :projects, null: false
      foreign_key :protocol_id, :survey_protocols, null: false
      Integer :year, null: false
      String :season, null: false
      String :title, null: false
      String :manifest, null: false
      String :fingerprint, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
