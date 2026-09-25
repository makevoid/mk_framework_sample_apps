# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:gardens) do
      primary_key :id
      String :name, null: false
      String :description, text: true, null: false
      Integer :width, null: false
      Integer :height, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
