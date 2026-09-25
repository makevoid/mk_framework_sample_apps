# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:editions) do
      primary_key :id
      String :name, null: false
      String :theme, null: false, default: ''
      Integer :issue_number, null: false, unique: true
      Integer :page_count, null: false, default: 6
      String :status, null: false, default: 'planning'
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
