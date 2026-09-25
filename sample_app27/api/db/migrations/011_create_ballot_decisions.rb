# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:ballot_decisions) do
      primary_key :id
      foreign_key :ballot_id, :submitted_ballots, null: false
      String :decision, null: false
      String :reason, text: true, null: false
      foreign_key :reviewer_id, :participant_accounts, null: false
      DateTime :created_at, null: false
    end
  end
end
