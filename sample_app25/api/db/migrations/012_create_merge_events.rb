# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:merge_events) do
      primary_key :id
      foreign_key :proposal_id, :identity_merge_proposals, null: false, unique: true
      String :reviewer, null: false
      String :notes, text: true, null: false
      String :before_state, text: true, null: false
      String :dependencies, text: true, null: false
      DateTime :undone_at
      String :undo_reason
      DateTime :created_at, null: false
    end
  end
end
