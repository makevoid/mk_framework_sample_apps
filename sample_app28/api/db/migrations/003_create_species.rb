# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:species) do
      primary_key :id
      foreign_key :world_id, :worlds, null: false
      String :name, null: false
      String :description, text: true, null: false
      String :kind, null: false
      String :habitats, null: false
      String :asset_key, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
