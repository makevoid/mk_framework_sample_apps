# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:links) do
      primary_key :id
      foreign_key :site_id, :sites, null: false
      foreign_key :upper_id, :contexts, null: false
      foreign_key :lower_id, :contexts, null: false
      String :notes, null: false
      unique [:upper_id, :lower_id]
      DateTime :created_at, null: false
    end
  end
end
