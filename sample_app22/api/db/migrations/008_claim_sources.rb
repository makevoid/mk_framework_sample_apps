# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:claim_sources) do
      primary_key :id
      foreign_key :claim_id, :claims, null: false
      foreign_key :source_id, :sources, null: false
      index [:claim_id, :source_id], unique: true
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
