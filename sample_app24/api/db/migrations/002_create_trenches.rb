# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:trenches) do
      primary_key :id
      foreign_key :site_id, :sites, null: false
      String :name, null: false
      Float :x, null: false
      Float :y, null: false
      Float :width, null: false
      Float :height, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
