# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:prototype_manifests) do
      primary_key :id
      foreign_key :game_id, :games, null: false
      foreign_key :ruleset_revision_id, :ruleset_revisions, null: false
      String :title, null: false
      String :manifest, text: true, null: false
      DateTime :created_at, null: false
    end
  end
end
