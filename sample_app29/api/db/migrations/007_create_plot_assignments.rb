# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:plot_assignments) do
      primary_key :id
      foreign_key :draft_id, :allocation_drafts, null: false
      foreign_key :household_id, :households, null: false
      String :title, null: false
      String :cells, text: true, null: false
      Integer :version, null: false, default: 1
      unique [:draft_id, :household_id]
      DateTime :created_at, null: false
    end
  end
end
