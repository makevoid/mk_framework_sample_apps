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

places_changes = proc do
  add_column :photos_json, String, text: true, null: false, default: '[]'
  add_column :version, Integer, null: false, default: 1
  add_column :visible, TrueClass, null: false, default: true
  add_index [:visible, :latitude, :longitude]
end

amenities_schema = proc do
  primary_key :id
  String :name, unique: true, null: false
end

place_amenities_schema = proc do
  foreign_key :place_id, :places, null: false, on_delete: :cascade
  foreign_key :amenity_id, :amenities, null: false, on_delete: :cascade
  primary_key [:place_id, :amenity_id]
end

submissions_schema = proc do
  primary_key :id
  foreign_key :user_id, :users, null: false, on_delete: :restrict
  foreign_key :place_id, :places, on_delete: :restrict
  Integer :base_version, null: false, default: 0
  String :payload_json, text: true, null: false
  String :status, null: false, default: 'pending'
  String :review_note, text: true, null: false, default: ''
  DateTime :created_at, null: false
  DateTime :reviewed_at
  foreign_key :reviewer_id, :users, on_delete: :restrict
  index [:status, :user_id]
end

Sequel.migration do
  change do
    create_table(:users, &users_schema)
    create_table(:sessions, &sessions_schema)
    create_table(:uploads, &uploads_schema)
    alter_table(:places, &places_changes)
    create_table(:amenities, &amenities_schema)
    create_table(:place_amenities, &place_amenities_schema)
    create_table(:submissions, &submissions_schema)
  end
end
