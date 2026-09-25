# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:auth_sessions) do
      primary_key :id
      foreign_key :account_id, :participant_accounts, null: false
      String :token_digest, null: false, unique: true
      DateTime :expires_at, null: false
      DateTime :created_at, null: false
    end
  end
end
