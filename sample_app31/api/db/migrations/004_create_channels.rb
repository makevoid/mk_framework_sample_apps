# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :channels do
      primary_key :id
      foreign_key :revision_id, :scenario_revisions, null: false
      foreign_key :from_node_id, :water_nodes, null: false
      foreign_key :to_node_id, :water_nodes, null: false
      String :name, null: false
      Integer :capacity, null: false
      Integer :loss_pct, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:revision_id, :from_node_id, :to_node_id]
    end
  end
end
