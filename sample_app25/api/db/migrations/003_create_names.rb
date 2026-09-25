# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:names) do
      primary_key :id
      foreign_key :person_id, :people, null: false
      String :text, null: false
      String :kind, null: false
      String :notes, text: true, null: false
      DateTime :created_at, null: false
    end
  end
end
