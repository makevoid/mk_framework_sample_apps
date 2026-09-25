# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:era_snapshots) do
      primary_key :id
      foreign_key :world_id, :worlds, null: false
      foreign_key :draft_id, :atlas_drafts, null: false
      foreign_key :parent_id, :era_snapshots, null: true
      Integer :year, null: false
      String :title, null: false
      String :manifest, text: true, null: false
      String :fingerprint, null: false
      unique [:draft_id]
      DateTime :created_at, null: false
    end
  end
end
