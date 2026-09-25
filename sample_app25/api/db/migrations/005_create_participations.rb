# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:participations) do
      primary_key :id
      foreign_key :event_id, :events, null: false
      foreign_key :person_id, :people, null: false
      String :role, null: false
      String :notes, text: true, null: false
      unique [:event_id, :person_id, :role]
      DateTime :created_at, null: false
    end
  end
end
