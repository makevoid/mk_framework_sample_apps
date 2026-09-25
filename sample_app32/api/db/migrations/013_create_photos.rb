# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :photos do
      primary_key :id
      foreign_key :encounter_id, :encounters, null: false
      String :caption, null: false
      String :source_type, null: false
      String :asset_key, null: true
      String :content_type, null: false
      File :data, null: true
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
