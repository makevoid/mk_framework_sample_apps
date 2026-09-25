# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :survey_protocols do
      primary_key :id
      foreign_key :project_id, :projects, null: false
      String :name, null: false
      String :survey_method, null: false
      String :target_group, null: false
      String :description, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
