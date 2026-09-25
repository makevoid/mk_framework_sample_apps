# frozen_string_literal: true

releases_schema = proc do
  primary_key :id
  String :title, null: false
  String :body, text: true, null: false
  Date :date, null: false
  TrueClass :published, null: false, default: false
  Integer :version, null: false, default: 1
end

requests_schema = proc do
  primary_key :id
  foreign_key :user_id, :users, null: false
  String :title, null: false
  String :description, text: true, null: false
  String :tag, null: false, default: 'experience'
  String :status, null: false, default: 'pending'
  String :image_url, null: false, default: ''
  foreign_key :merged_into, :requests
  foreign_key :release_id, :releases, on_delete: :set_null
  DateTime :created_at, null: false
  Integer :version, null: false, default: 1
end

votes_schema = proc do
  primary_key :id
  foreign_key :request_id, :requests, null: false, on_delete: :cascade
  foreign_key :user_id, :users, null: false
  unique [:request_id, :user_id]
end

comments_schema = proc do
  primary_key :id
  foreign_key :request_id, :requests, null: false, on_delete: :cascade
  foreign_key :user_id, :users, null: false
  String :body, text: true, null: false
  DateTime :created_at, null: false
end

history_schema = proc do
  primary_key :id
  foreign_key :request_id, :requests, null: false, on_delete: :cascade
  foreign_key :user_id, :users, null: false
  String :from_status
  String :to_status, null: false
  String :note, null: false, default: ''
  DateTime :created_at, null: false
end

Sequel.migration do
  change do
    create_table(:releases, &releases_schema)
    create_table(:requests, &requests_schema)
    create_table(:votes, &votes_schema)
    create_table(:comments, &comments_schema)
    create_table(:history, &history_schema)
  end
end
