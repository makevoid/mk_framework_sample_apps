# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:road_segments) do
      primary_key :id
      foreign_key :draft_id, :atlas_drafts, null: false
      foreign_key :from_cell_id, :hex_cells, null: false
      foreign_key :to_cell_id, :hex_cells, null: false
      String :name, null: false
      Integer :version, null: false, default: 1
      unique [:draft_id, :from_cell_id, :to_cell_id]
      DateTime :created_at, null: false
    end
  end
end
