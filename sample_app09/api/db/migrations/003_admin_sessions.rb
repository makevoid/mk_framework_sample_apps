# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :admin_sessions do
      String :token_digest, primary_key: true
      DateTime :expires_at, null: false
    end
  end
end
