# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :turn_inputs do
      primary_key :id
      foreign_key :run_id, :simulation_runs, null: false
      Integer :number, null: false
      String :inputs, null: false
      Integer :opening, null: false
      Integer :inflow, null: false
      Integer :delivered, null: false
      Integer :lost, null: false
      Integer :spilled, null: false
      Integer :closing, null: false
      Integer :shortage, null: false
      String :ledger, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:run_id, :number]
    end
  end
end
