# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:audit_events) do
      primary_key :id
      String :name, null: false
      String :entity, null: false
      Integer :entity_id, null: false
      String :details, null: false, default: ''
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
