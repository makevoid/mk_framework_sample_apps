# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :scenario_revisions do
      primary_key :id
      foreign_key :network_id, :networks, null: false
      String :title, null: false
      String :description, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
