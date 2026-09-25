# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:terrain_revisions) do
      primary_key :id
      foreign_key :draft_id, :atlas_drafts, null: false
      foreign_key :cell_id, :hex_cells, null: false
      String :terrain, null: false
      TrueClass :outlet, null: false, default: false
      DateTime :created_at, null: false
    end
  end
end
