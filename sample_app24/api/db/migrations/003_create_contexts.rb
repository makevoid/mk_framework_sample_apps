# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:contexts) do
      primary_key :id
      foreign_key :trench_id, :trenches, null: false
      String :name, null: false
      String :kind, null: false
      String :description, text: true, null: false
      String :dating, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
