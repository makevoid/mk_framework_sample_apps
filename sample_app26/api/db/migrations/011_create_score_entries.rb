# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:score_entries) do
      primary_key :id
      foreign_key :session_id, :sessions, null: false
      foreign_key :seat_id, :seats, null: false
      Integer :value, null: false
      String :notes, text: true, null: false
      unique [:session_id, :seat_id]
      DateTime :created_at, null: false
    end
  end
end
