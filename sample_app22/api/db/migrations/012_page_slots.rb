# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:page_slots) do
      primary_key :id
      foreign_key :edition_id, :editions, null: false
      foreign_key :revision_id, :revisions
      Integer :page_number, null: false
      index [:edition_id, :page_number], unique: true
      index [:edition_id, :revision_id], unique: true
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
