# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:tree_snapshots) do
      primary_key :id
      foreign_key :tree_id, :research_trees, null: false
      String :title, null: false
      String :notes, text: true, null: false
      String :manifest, text: true, null: false
      DateTime :created_at, null: false
    end
  end
end
