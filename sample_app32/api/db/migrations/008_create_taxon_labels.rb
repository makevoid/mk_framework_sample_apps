# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :taxon_labels do
      primary_key :id
      foreign_key :project_id, :projects, null: false
      String :common_name, null: false
      String :latin_name, null: false
      String :group, null: false
      String :asset_key, null: false
      String :notes, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
