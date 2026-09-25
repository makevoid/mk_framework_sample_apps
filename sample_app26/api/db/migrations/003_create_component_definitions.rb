# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:component_definitions) do
      primary_key :id
      foreign_key :game_id, :games, null: false
      String :name, null: false
      String :kind, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
