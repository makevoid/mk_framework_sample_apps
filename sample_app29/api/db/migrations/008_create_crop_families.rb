# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:crop_families) do
      primary_key :id
      foreign_key :garden_id, :gardens, null: false
      String :name, null: false
      String :asset_key, null: false
      String :notes, text: true, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
