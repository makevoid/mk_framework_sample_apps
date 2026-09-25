# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:historical_events) do
      primary_key :id
      foreign_key :draft_id, :atlas_drafts, null: false
      Integer :year, null: false
      String :title, null: false
      String :description, text: true, null: false
      String :cells, text: true, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
