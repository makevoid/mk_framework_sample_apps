# frozen_string_literal: true

entries_schema = proc do
  primary_key :id
  Date :date, null: false, unique: true
  String :title, null: false
  String :explanation, text: true, null: false
  String :media_type, null: false
  String :url, null: false
  String :thumbnail_url, null: false, default: ''
  String :copyright, null: false
  DateTime :fetched_at, null: false
end

collections_schema = proc do
  primary_key :id
  foreign_key :user_id, :users, null: false
  String :name, null: false
  String :description, null: false, default: ''
  Integer :version, null: false, default: 1
end

saved_entries_schema = proc do
  primary_key :id
  foreign_key :collection_id, :collections, null: false, on_delete: :cascade
  foreign_key :entry_id, :entries, null: false
  String :notes, text: true, null: false, default: ''
  Integer :version, null: false, default: 1
  unique [:collection_id, :entry_id]
end

observations_schema = proc do
  primary_key :id
  foreign_key :user_id, :users, null: false
  String :title, null: false
  Date :date, null: false
  String :equipment, null: false
  String :conditions, null: false
  String :notes, text: true, null: false, default: ''
  String :image_url, null: false, default: ''
  Integer :version, null: false, default: 1
end

Sequel.migration do
  change do
    create_table(:entries, &entries_schema)
    create_table(:collections, &collections_schema)
    create_table(:saved_entries, &saved_entries_schema)
    create_table(:observations, &observations_schema)
  end
end
