# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:bed_cells) do
      primary_key :id
      foreign_key :garden_id, :gardens, null: false
      Integer :x, null: false
      Integer :y, null: false
      String :kind, null: false, default: 'bed'
      Integer :version, null: false, default: 1
      unique [:garden_id, :x, :y]
      DateTime :created_at, null: false
    end
  end
end
