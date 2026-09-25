# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:turn_events) do
      primary_key :id
      foreign_key :session_id, :sessions, null: false
      foreign_key :seat_id, :seats, null: false
      Integer :number, null: false
      String :action, null: false
      String :notes, text: true, null: false
      unique [:session_id, :number]
      DateTime :created_at, null: false
    end
  end
end
