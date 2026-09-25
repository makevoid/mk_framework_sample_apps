# frozen_string_literal: true

entries_changes = proc do
  add_index :slug, unique: true
  add_column :featured, TrueClass, null: false, default: false
  add_column :series, String, null: false, default: ''
  add_column :source_url, String, null: false, default: ''
  add_column :demo_url, String, null: false, default: ''
  add_column :published_at, DateTime
end

tags_schema = proc do
  primary_key :id
  String :name, null: false, unique: true
end

entry_tags_schema = proc do
  foreign_key :entry_id, :entries, null: false, on_delete: :cascade
  foreign_key :tag_id, :tags, null: false, on_delete: :cascade
  primary_key [:entry_id, :tag_id]
end

entry_links_schema = proc do
  foreign_key :entry_id, :entries, null: false, on_delete: :cascade
  foreign_key :related_id, :entries, null: false, on_delete: :cascade
  primary_key [:entry_id, :related_id]
end

entry_images_schema = proc do
  primary_key :id
  foreign_key :entry_id, :entries, null: false, on_delete: :cascade
  String :url, null: false
  String :caption, null: false, default: ''
  Integer :position, null: false
end

admin_sessions_schema = proc do
  String :token_digest, primary_key: true
  DateTime :expires_at, null: false
end

uploads_schema = proc do
  String :id, primary_key: true
  String :content_type, null: false
  File :data, null: false
end

Sequel.migration do
  change do
    alter_table(:entries, &entries_changes)
    create_table(:tags, &tags_schema)
    create_table(:entry_tags, &entry_tags_schema)
    create_table(:entry_links, &entry_links_schema)
    create_table(:entry_images, &entry_images_schema)
    create_table(:admin_sessions, &admin_sessions_schema)
    create_table(:uploads, &uploads_schema)
  end
end
