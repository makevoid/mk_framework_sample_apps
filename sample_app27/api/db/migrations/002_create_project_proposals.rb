# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:project_proposals) do
      primary_key :id
      foreign_key :round_id, :rounds, null: false
      String :title, null: false
      String :description, text: true, null: false
      String :category, null: false
      String :asset_key, null: false, default: 'pocket-garden'
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
