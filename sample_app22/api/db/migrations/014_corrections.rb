# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:corrections) do
      primary_key :id
      foreign_key :snapshot_id, :snapshots, null: false
      foreign_key :story_id, :stories, null: false
      foreign_key :revision_id, :revisions, null: false, unique: true
      String :reason, text: true, null: false
      foreign_key :published_snapshot_id, :snapshots
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
