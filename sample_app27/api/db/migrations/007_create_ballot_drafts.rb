# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:ballot_drafts) do
      primary_key :id
      foreign_key :round_id, :rounds, null: false
      foreign_key :account_id, :participant_accounts, null: false
      String :choices, text: true, null: false
      Integer :version, null: false, default: 1
      unique [:round_id, :account_id]
      DateTime :created_at, null: false
    end
  end
end
