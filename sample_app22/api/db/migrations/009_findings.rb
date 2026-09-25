# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:findings) do
      primary_key :id
      foreign_key :claim_id, :claims, null: false
      Integer :claim_version, null: false
      String :result, null: false
      String :reviewer, null: false
      String :notes, text: true, null: false
      String :evidence, text: true, null: false
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
