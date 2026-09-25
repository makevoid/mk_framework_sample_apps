# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:households) do
      primary_key :id
      foreign_key :garden_id, :gardens, null: false
      String :name, null: false
      String :description, text: true, null: false
      String :color, null: false, default: 'sage'
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
