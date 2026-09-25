# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:finds) do
      primary_key :id
      foreign_key :site_id, :sites, null: false
      String :name, null: false
      String :material, null: false
      String :description, text: true, null: false
      String :asset_key, null: false, default: 'ceramic-fragment'
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
