# frozen_string_literal: true

users_schema = proc do
  primary_key :id
  String :name, null: false
  String :email, null: false, unique: true
  String :password_hash, null: false
  String :role, null: false
  DateTime :created_at, null: false
end

sessions_schema = proc do
  String :token_digest, primary_key: true
  foreign_key :user_id, :users, null: false, on_delete: :cascade
  DateTime :expires_at, null: false
end

uploads_schema = proc do
  String :id, primary_key: true
  foreign_key :user_id, :users, null: false, on_delete: :cascade
  String :content_type, null: false
  File :data, null: false
end

listings_changes = proc do
  add_foreign_key :owner_id, :users, null: false, on_delete: :restrict
  add_column :specs_json, String, text: true, null: false, default: '{}'
  add_column :review_note, String, null: false, default: ''
  add_index [:status, :category, :town]
end

photos_schema = proc do
  primary_key :id
  foreign_key :listing_id, :listings, null: false, on_delete: :cascade
  String :url, null: false
  Integer :position, null: false
end

favorites_schema = proc do
  foreign_key :listing_id, :listings, null: false, on_delete: :cascade
  foreign_key :user_id, :users, null: false, on_delete: :cascade
  primary_key [:listing_id, :user_id]
end

saved_searches_schema = proc do
  primary_key :id
  foreign_key :user_id, :users, null: false, on_delete: :cascade
  String :name, null: false
  String :filters_json, text: true, null: false
end

inquiries_schema = proc do
  primary_key :id
  foreign_key :listing_id, :listings, null: false, on_delete: :restrict
  foreign_key :buyer_id, :users, null: false, on_delete: :restrict
  String :message, text: true, null: false
  String :reply, text: true, null: false, default: ''
  DateTime :created_at, null: false
end

reports_schema = proc do
  primary_key :id
  foreign_key :listing_id, :listings, null: false, on_delete: :restrict
  foreign_key :user_id, :users, null: false, on_delete: :restrict
  String :reason, text: true, null: false
  String :status, null: false, default: 'open'
  DateTime :created_at, null: false
end

Sequel.migration do
  change do
    create_table(:users, &users_schema)
    create_table(:sessions, &sessions_schema)
    create_table(:uploads, &uploads_schema)
    alter_table(:listings, &listings_changes)
    create_table(:photos, &photos_schema)
    create_table(:favorites, &favorites_schema)
    create_table(:saved_searches, &saved_searches_schema)
    create_table(:inquiries, &inquiries_schema)
    create_table(:reports, &reports_schema)
  end
end
