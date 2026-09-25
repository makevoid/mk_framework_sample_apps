# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:review_decisions) do
      primary_key :id
      String :target_type, null: false
      Integer :target_id, null: false
      String :decision, null: false
      String :reviewer, null: false
      String :notes, null: false
      unique [:target_type, :target_id]
      DateTime :created_at, null: false
    end
  end
end
