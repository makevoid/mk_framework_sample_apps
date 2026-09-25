# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :battery_definitions do
      primary_key :id
      foreign_key :revision_id, :scenario_revisions, null: false
      String :name, null: false
      Integer :capacity, null: false
      Integer :initial_units, null: false
      Integer :charge_limit, null: false
      Integer :discharge_limit, null: false
      Integer :charge_efficiency, null: false
      Integer :discharge_efficiency, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique :revision_id
    end
  end
end
