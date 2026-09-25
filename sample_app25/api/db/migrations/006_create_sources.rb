# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:sources) do
      primary_key :id
      foreign_key :tree_id, :research_trees, null: false
      String :title, null: false
      String :reference, null: false
      String :kind, null: false
      String :notes, text: true, null: false
      String :asset_key, null: false, default: 'archive-table'
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
