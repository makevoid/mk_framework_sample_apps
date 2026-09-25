# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :visits do
      primary_key :id
      foreign_key :project_id, :projects, null: false
      String :kind, null: false
      foreign_key :protocol_id, :survey_protocols, null: true
      foreign_key :site_id, :sites, null: true
      foreign_key :route_id, :route_definitions, null: true
      String :title, null: false
      String :date, null: false
      String :season, null: false
      Integer :start_minute, null: false
      Integer :end_minute, null: false
      String :notes, null: false
      String :location_manifest, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
