# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:habitat_cells) do
      primary_key :id
      foreign_key :world_id, :worlds, null: false
      Integer :x, null: false
      Integer :y, null: false
      String :habitat, null: false, default: 'meadow'
      String :populations, text: true, null: false, default: '{}'
      Integer :version, null: false, default: 1
      unique [:world_id, :x, :y]
      DateTime :created_at, null: false
    end
  end
end
