# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:test_questions) do
      primary_key :id
      foreign_key :game_id, :games, null: false
      String :prompt, null: false
      TrueClass :required, null: false, default: true
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
