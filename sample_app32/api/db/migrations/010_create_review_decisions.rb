# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :review_decisions do
      primary_key :id
      foreign_key :encounter_id, :encounters, null: false
      foreign_key :proposal_id, :identification_proposals, null: true
      String :outcome, null: false
      String :reviewer, null: false
      String :rationale, null: false
      String :evidence_fingerprint, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
