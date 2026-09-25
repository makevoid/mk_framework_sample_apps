# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:result_snapshots) do
      primary_key :id
      foreign_key :round_id, :rounds, null: false
      foreign_key :count_id, :count_runs, null: false, unique: true
      foreign_key :supersedes_id, :result_snapshots
      String :title, null: false
      String :reason, text: true, null: false
      String :manifest, text: true, null: false
      DateTime :created_at, null: false
    end
  end
end
