# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:water_quotas) do
      primary_key :id
      foreign_key :season_id, :seasons, null: false
      Integer :week, null: false
      Integer :budget_liters, null: false
      Integer :version, null: false, default: 1
      unique [:season_id, :week]
      DateTime :created_at, null: false
    end
  end
end
