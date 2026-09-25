# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:count_runs) do
      primary_key :id
      foreign_key :round_id, :rounds, null: false
      String :fingerprint, null: false
      String :inputs, text: true, null: false
      Integer :remaining_cents, null: false
      DateTime :created_at, null: false
    end
  end
end
