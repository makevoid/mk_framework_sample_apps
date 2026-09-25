# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:pitches) do
      primary_key :id
      foreign_key :edition_id, :editions, null: false
      foreign_key :section_id, :sections, null: false
      String :title, null: false
      String :angle, text: true, null: false
      String :reporter, null: false
      String :status, null: false, default: 'proposed'
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
