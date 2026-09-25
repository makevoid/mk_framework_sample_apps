# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:suppliers) do
      primary_key :id
      String :name, null: false
      String :contact, null: false, default: ''
      Integer :lead_days, null: false, default: 7
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
