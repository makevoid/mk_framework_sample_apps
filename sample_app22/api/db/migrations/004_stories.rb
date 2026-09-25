# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:stories) do
      primary_key :id
      foreign_key :edition_id, :editions, null: false
      foreign_key :section_id, :sections, null: false
      foreign_key :pitch_id, :pitches, null: false, unique: true
      String :reporter, null: false
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
