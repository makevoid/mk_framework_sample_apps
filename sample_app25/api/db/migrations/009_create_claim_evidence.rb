# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:claim_evidence) do
      primary_key :id
      foreign_key :claim_id, :relationship_claims, null: false
      foreign_key :excerpt_id, :excerpts, null: false
      String :stance, null: false
      String :notes, text: true, null: false
      unique [:claim_id, :excerpt_id]
      DateTime :created_at, null: false
    end
  end
end
