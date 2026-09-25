# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:workstations) do
      primary_key :id
      String :name, null: false
      String :description, null: false, default: ''
      String :status, null: false, default: 'ready'
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
