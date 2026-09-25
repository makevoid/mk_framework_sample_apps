# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:change_proposals) do
      primary_key :id
      foreign_key :draft_id, :atlas_drafts, null: false
      String :title, null: false
      String :description, text: true, null: false
      String :kind, null: false
      Integer :subject_id, null: false
      String :value, text: true, null: false
      String :event_title, null: false
      String :status, null: false, default: 'pending'
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
