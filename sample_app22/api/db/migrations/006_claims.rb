# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:claims) do
      primary_key :id
      foreign_key :revision_id, :revisions, null: false
      String :text, text: true, null: false
      TrueClass :mandatory, null: false, default: true
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
