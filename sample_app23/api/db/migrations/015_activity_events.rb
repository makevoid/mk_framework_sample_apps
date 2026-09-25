# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :activity_events do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      String :message, null: false
      Integer :record_id
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
