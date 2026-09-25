# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:territory_drafts) do
      primary_key :id
      foreign_key :draft_id, :atlas_drafts, null: false
      foreign_key :faction_id, :factions, null: false
      String :cells, text: true, null: false
      TrueClass :allow_enclaves, null: false, default: false
      Integer :version, null: false, default: 1
      unique [:draft_id, :faction_id]
      DateTime :created_at, null: false
    end
  end
end
