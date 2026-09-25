# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:session_amendments) do
      primary_key :id
      foreign_key :session_id, :sessions, null: false
      String :kind, null: false
      Integer :record_id, null: false
      String :value, text: true, null: false
      String :reason, text: true, null: false
      String :author, null: false
      DateTime :created_at, null: false
    end
  end
end
