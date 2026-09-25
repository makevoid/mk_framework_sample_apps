# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :duplicate_members do
      primary_key :id
      foreign_key :group_id, :duplicate_groups, null: false
      foreign_key :encounter_id, :encounters, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:group_id, :encounter_id]
    end
  end
end
