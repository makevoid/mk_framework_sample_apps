# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:snapshots) do
      primary_key :id
      foreign_key :edition_id, :editions, null: false
      Integer :number, null: false
      String :manifest, text: true, null: false
      index [:edition_id, :number], unique: true
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
