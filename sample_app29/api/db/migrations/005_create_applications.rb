# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:applications) do
      primary_key :id
      foreign_key :season_id, :seasons, null: false
      foreign_key :household_id, :households, null: false
      Integer :min_cells, null: false
      Integer :max_cells, null: false
      foreign_key :preferred_household_id, :households
      String :notes, text: true, null: false
      Integer :version, null: false, default: 1
      unique [:season_id, :household_id]
      DateTime :created_at, null: false
    end
  end
end
