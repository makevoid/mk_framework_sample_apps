# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:submitted_ballots) do
      primary_key :id
      foreign_key :round_id, :rounds, null: false
      foreign_key :account_id, :participant_accounts, null: false
      unique [:round_id, :account_id]
      DateTime :created_at, null: false
    end
  end
end
