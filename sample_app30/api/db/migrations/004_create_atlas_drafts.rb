# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:atlas_drafts) do
      primary_key :id
      foreign_key :world_id, :worlds, null: false
      foreign_key :base_snapshot_id, :era_snapshots, null: true
      String :title, null: false
      Integer :year, null: false
      String :status, null: false, default: 'draft'
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
