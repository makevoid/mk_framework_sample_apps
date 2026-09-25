# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:rule_snapshots) do
      primary_key :id
      foreign_key :round_id, :rounds, null: false, unique: true
      String :manifest, text: true, null: false
      DateTime :created_at, null: false
    end
  end
end
