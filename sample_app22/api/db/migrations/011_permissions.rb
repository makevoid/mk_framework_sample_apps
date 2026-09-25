# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:permissions) do
      primary_key :id
      foreign_key :media_asset_id, :media_assets, null: false
      String :decision, null: false
      String :reviewer, null: false
      String :notes, text: true, null: false
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
