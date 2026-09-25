# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:relationship_claims) do
      primary_key :id
      foreign_key :tree_id, :research_trees, null: false
      foreign_key :parent_id, :people, null: false
      foreign_key :child_id, :people, null: false
      String :kind, null: false, default: 'parent'
      String :argument, text: true, null: false
      String :status, null: false, default: 'proposed'
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
