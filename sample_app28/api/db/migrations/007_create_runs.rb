# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:runs) do
      primary_key :id
      foreign_key :scenario_id, :scenario_snapshots, null: false
      foreign_key :parent_id, :runs
      Integer :branch_turn
      String :title, null: false
      Integer :seed, null: false
      Integer :current_turn, null: false, default: 0
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
