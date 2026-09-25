# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:interventions) do
      primary_key :id
      foreign_key :run_id, :runs, null: false
      Integer :turn_number, null: false
      String :kind, null: false
      Integer :cell_id
      Integer :species_id
      Integer :value, null: false
      String :reason, text: true, null: false
      DateTime :created_at, null: false
    end
  end
end
