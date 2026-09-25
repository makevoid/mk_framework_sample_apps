# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:population_events) do
      primary_key :id
      foreign_key :turn_id, :turn_states, null: false
      Integer :cell_id, null: false
      Integer :species_id, null: false
      String :phase, null: false
      Integer :delta, null: false
      String :explanation, text: true, null: false
      DateTime :created_at, null: false
    end
  end
end
