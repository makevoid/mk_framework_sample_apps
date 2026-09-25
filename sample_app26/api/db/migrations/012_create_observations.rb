# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:observations) do
      primary_key :id
      foreign_key :session_id, :sessions, null: false
      foreign_key :question_id, :test_questions, null: false
      String :text, text: true, null: false
      unique [:session_id, :question_id]
      DateTime :created_at, null: false
    end
  end
end
