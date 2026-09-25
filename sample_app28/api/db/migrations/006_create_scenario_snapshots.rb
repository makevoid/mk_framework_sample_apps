# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:scenario_snapshots) do
      primary_key :id
      foreign_key :world_id, :worlds, null: false
      foreign_key :rule_revision_id, :rule_revisions, null: false
      String :title, null: false
      String :manifest, text: true, null: false
      String :fingerprint, null: false
      DateTime :created_at, null: false
    end
  end
end
