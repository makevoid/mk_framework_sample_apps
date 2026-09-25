# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:people) do
      primary_key :id
      foreign_key :tree_id, :research_trees, null: false
      String :display_name, null: false
      String :biography, text: true, null: false
      String :portrait, null: false, default: 'mira-portrait'
      Integer :birth_earliest
      Integer :birth_latest
      Integer :death_earliest
      Integer :death_latest
      foreign_key :merged_into_id, :people
      Integer :version, null: false, default: 1
      Integer :dependency_version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
