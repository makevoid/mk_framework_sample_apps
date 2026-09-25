# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:identity_merge_proposals) do
      primary_key :id
      foreign_key :tree_id, :research_trees, null: false
      foreign_key :source_id, :people, null: false
      foreign_key :target_id, :people, null: false
      String :reason, text: true, null: false
      String :status, null: false, default: 'proposed'
      Integer :source_version, null: false
      Integer :target_version, null: false
      DateTime :created_at, null: false
    end
  end
end
