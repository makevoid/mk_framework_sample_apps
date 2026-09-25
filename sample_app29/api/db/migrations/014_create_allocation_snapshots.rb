# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:allocation_snapshots) do
      primary_key :id
      foreign_key :season_id, :seasons, null: false, unique: true
      foreign_key :draft_id, :allocation_drafts, null: false, unique: true
      String :title, null: false
      String :manifest, text: true, null: false
      String :fingerprint, null: false
      DateTime :created_at, null: false
    end
  end
end
