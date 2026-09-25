# frozen_string_literal: true

events_changes = proc do
  add_foreign_key :user_id, :users, null: false, on_delete: :restrict
  add_column :status, String, null: false, default: 'draft'
  add_column :tags_json, String, null: false, default: '[]'
  add_column :version, Integer, null: false, default: 1
end

speakers_schema = proc do
  primary_key :id
  foreign_key :event_id, :events, null: false, on_delete: :cascade
  String :name, null: false
  String :bio, text: true, null: false
end

workshops_schema = proc do
  primary_key :id
  foreign_key :event_id, :events, null: false, on_delete: :cascade
  foreign_key :speaker_id, :speakers, on_delete: :set_null
  String :title, null: false
  String :agenda, text: true, null: false
  DateTime :starts_at, null: false
  DateTime :ends_at, null: false
  Integer :capacity, null: false
  Integer :version, null: false, default: 1
  check(Sequel.lit('capacity > 0'))
  check { ends_at > starts_at }
end

registrations_schema = proc do
  primary_key :id
  foreign_key :workshop_id, :workshops, null: false, on_delete: :restrict
  foreign_key :user_id, :users, null: false, on_delete: :restrict
  String :status, null: false
  DateTime :created_at, null: false
  DateTime :checked_in_at
  unique [:workshop_id, :user_id]
  index [:workshop_id, :status, :created_at, :id]
end

Sequel.migration do
  change do
    alter_table(:events, &events_changes)
    create_table(:speakers, &speakers_schema)
    create_table(:workshops, &workshops_schema)
    create_table(:registrations, &registrations_schema)
  end
end
