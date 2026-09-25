# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :interval_states do
      primary_key :id
      foreign_key :run_id, :simulation_runs, null: false
      Integer :number, null: false
      Integer :opening, null: false
      Integer :generation, null: false
      Integer :requested, null: false
      Integer :delivered, null: false
      Integer :fixed_unmet, null: false
      Integer :task_unmet, null: false
      Integer :loss, null: false
      Integer :curtailment, null: false
      Integer :closing, null: false
      Integer :charge_input, null: false
      Integer :charged, null: false
      Integer :discharged, null: false
      Integer :discharge_output, null: false
      String :mode, null: false
      String :explanation, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:run_id, :number]
    end
  end
end
