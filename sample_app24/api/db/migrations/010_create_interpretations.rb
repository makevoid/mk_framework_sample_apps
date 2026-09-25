# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:interpretations) do
      primary_key :id
      foreign_key :site_id, :sites, null: false
      foreign_key :parent_id, :interpretations
      String :title, null: false
      String :narrative, text: true, null: false
      String :evidence, text: true, null: false
      String :fingerprint, null: false
      DateTime :created_at, null: false
    end
  end
end
