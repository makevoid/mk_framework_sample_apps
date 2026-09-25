# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:settlements) do
      primary_key :id
      foreign_key :draft_id, :atlas_drafts, null: false
      foreign_key :cell_id, :hex_cells, null: false
      String :name, null: false
      String :kind, null: false
      String :description, text: true, null: false
      Integer :version, null: false, default: 1
      unique [:draft_id, :cell_id]
      DateTime :created_at, null: false
    end
  end
end
