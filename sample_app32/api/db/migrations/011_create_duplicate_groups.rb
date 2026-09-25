# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :duplicate_groups do
      primary_key :id
      foreign_key :visit_id, :visits, null: false
      foreign_key :canonical_encounter_id, :encounters, null: false
      String :reason, null: false
      String :status, null: false, default: 'active'
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
