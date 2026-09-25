# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :scenario_revisions do
      primary_key :id
      foreign_key :neighborhood_id, :neighborhoods, null: false
      Integer :parent_run_id, null: true
      String :title, null: false
      String :description, null: false, default: ''
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
