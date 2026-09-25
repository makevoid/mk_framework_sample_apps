# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:sections) do
      primary_key :id
      String :name, null: false, unique: true
      String :description, null: false, default: ''
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
