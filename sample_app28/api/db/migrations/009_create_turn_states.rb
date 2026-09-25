# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:turn_states) do
      primary_key :id
      foreign_key :run_id, :runs, null: false
      Integer :number, null: false
      String :state, text: true, null: false
      String :fingerprint, null: false
      unique [:run_id, :number]
      DateTime :created_at, null: false
    end
  end
end
