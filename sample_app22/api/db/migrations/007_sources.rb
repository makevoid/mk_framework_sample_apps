# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:sources) do
      primary_key :id
      String :name, null: false
      String :kind, null: false, default: 'document'
      String :reference, null: false, default: ''
      String :excerpt, text: true, null: false
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
