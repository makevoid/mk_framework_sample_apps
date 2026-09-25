# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:participant_accounts) do
      primary_key :id
      String :name, null: false
      String :email, null: false, unique: true
      String :password_hash, null: false
      String :role, null: false, default: 'member'
      DateTime :created_at, null: false
    end
  end
end
