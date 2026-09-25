# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :effort_records do
      primary_key :id
      foreign_key :visit_id, :visits, null: false
      Integer :active_minutes, null: false
      Integer :observer_count, null: false
      Integer :distance_m, null: false
      String :covered_sites, null: false
      String :weather, null: false
      String :notes, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique :visit_id
    end
  end
end
