# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:hex_cells) do
      primary_key :id
      foreign_key :world_id, :worlds, null: false
      Integer :q, null: false
      Integer :r, null: false
      unique [:world_id, :q, :r]
      DateTime :created_at, null: false
    end
  end
end
