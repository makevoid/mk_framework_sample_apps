# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:excerpts) do
      primary_key :id
      foreign_key :source_id, :sources, null: false
      String :locator, null: false
      String :text, text: true, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
