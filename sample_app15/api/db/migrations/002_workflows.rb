# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:users) do
      primary_key :id
      String :name, null: false
      String :email, null: false, unique: true
      String :password_hash, null: false
      String :role, null: false
      DateTime :created_at, null: false
    end
    create_table(:sessions) do
      String :token_digest, primary_key: true
      foreign_key :user_id, :users, null: false, on_delete: :cascade
      DateTime :expires_at, null: false
    end
    create_table(:uploads) do
      String :id, primary_key: true
      foreign_key :user_id, :users, null: false, on_delete: :cascade
      String :content_type, null: false
      File :data, null: false
    end
  end
end
