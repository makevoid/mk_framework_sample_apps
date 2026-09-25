# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:seats) do
      primary_key :id
      foreign_key :session_id, :sessions, null: false
      Integer :position, null: false
      String :name, null: false
      unique [:session_id, :position]
      DateTime :created_at, null: false
    end
  end
end
