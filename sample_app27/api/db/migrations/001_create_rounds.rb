# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:rounds) do
      primary_key :id
      String :name, null: false
      String :description, text: true, null: false
      Integer :budget_cents, null: false
      String :status, null: false, default: 'draft'
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
