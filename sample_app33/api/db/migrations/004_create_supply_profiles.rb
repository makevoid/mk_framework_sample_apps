# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :supply_profiles do
      primary_key :id
      foreign_key :generator_id, :generators, null: false
      String :units, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique :generator_id
    end
  end
end
