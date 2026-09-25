# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:allocation_drafts) do
      primary_key :id
      foreign_key :season_id, :seasons, null: false
      String :name, null: false
      String :explanation, text: true, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
