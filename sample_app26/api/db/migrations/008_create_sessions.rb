# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:sessions) do
      primary_key :id
      foreign_key :prototype_id, :prototype_manifests, null: false
      foreign_key :scenario_id, :scenarios, null: false
      String :title, null: false
      String :setup, text: true, null: false
      String :status, null: false, default: 'open'
      Integer :version, null: false, default: 1
      DateTime :closed_at
      String :closure, text: true
      DateTime :created_at, null: false
    end
  end
end
