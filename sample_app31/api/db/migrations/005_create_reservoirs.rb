# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :reservoirs do
      primary_key :id
      foreign_key :node_id, :water_nodes, null: false
      Integer :capacity, null: false
      Integer :initial_units, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique :node_id
    end
  end
end
