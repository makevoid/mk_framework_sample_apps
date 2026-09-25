# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :identification_proposals do
      primary_key :id
      foreign_key :encounter_id, :encounters, null: false
      foreign_key :taxon_id, :taxon_labels, null: false
      String :confidence, null: false
      String :rationale, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
