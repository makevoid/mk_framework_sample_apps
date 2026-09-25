# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:review_decisions) do
      primary_key :id
      foreign_key :claim_id, :relationship_claims, null: false, unique: true
      String :decision, null: false
      String :reviewer, null: false
      String :notes, text: true, null: false
      String :evidence, text: true, null: false
      String :fingerprint, null: false
      DateTime :created_at, null: false
    end
  end
end
