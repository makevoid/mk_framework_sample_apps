# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:rule_revisions) do
      primary_key :id
      foreign_key :world_id, :worlds, null: false
      String :title, null: false
      Integer :growth_pct, null: false
      Integer :birth_pct, null: false
      Integer :mortality_pct, null: false
      Integer :migration_pct, null: false
      Integer :capacity, null: false
      DateTime :created_at, null: false
    end
  end
end
