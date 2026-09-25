# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:component_revisions) do
      primary_key :id
      foreign_key :definition_id, :component_definitions, null: false
      String :title, null: false
      String :text, text: true, null: false
      String :asset_key, null: false, default: 'mosskeeper'
      DateTime :created_at, null: false
    end
  end
end
