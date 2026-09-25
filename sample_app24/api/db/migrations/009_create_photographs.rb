# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:photographs) do
      primary_key :id
      foreign_key :context_id, :contexts, null: false
      String :asset_key, null: false
      String :caption, null: false
      String :credit, null: false
      DateTime :created_at, null: false
    end
  end
end
