# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:events) do
      primary_key :id
      foreign_key :tree_id, :research_trees, null: false
      String :title, null: false
      String :kind, null: false
      String :place, null: false
      Integer :earliest
      Integer :latest
      String :notes, text: true, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
