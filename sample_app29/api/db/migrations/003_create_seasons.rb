# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:seasons) do
      primary_key :id
      foreign_key :garden_id, :gardens, null: false
      Integer :year, null: false
      String :name, null: false
      String :status, null: false, default: 'planning'
      Integer :version, null: false, default: 1
      unique [:garden_id, :year]
      DateTime :created_at, null: false
    end
  end
end
