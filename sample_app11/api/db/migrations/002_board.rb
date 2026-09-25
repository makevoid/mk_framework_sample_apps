# frozen_string_literal: true

users_schema = proc do
  primary_key :id
  String :name, null: false
  String :email, null: false, unique: true
  String :password_hash, null: false
  String :role, null: false
  DateTime :created_at, null: false
end

companies_schema = proc do
  primary_key :id
  foreign_key :owner_id, :users, null: false, unique: true, on_delete: :restrict
  String :name, null: false
  String :description, text: true, null: false, default: ''
  String :location, null: false, default: ''
  String :website, null: false, default: ''
  String :logo, null: false, default: 'company-northstar'
  String :size, null: false, default: '1–10 people'
end

jobs_changes = proc do
  add_foreign_key :company_id, :companies, null: false, on_delete: :restrict
  add_column :expires_at, Date, null: false
  add_column :review_note, String, null: false, default: ''
end

skills_schema = proc do
  primary_key :id
  String :name, null: false, unique: true
end

job_skills_schema = proc do
  foreign_key :job_id, :jobs, null: false, on_delete: :cascade
  foreign_key :skill_id, :skills, null: false, on_delete: :cascade
  String :importance, null: false
  primary_key [:job_id, :skill_id]
end

applications_schema = proc do
  primary_key :id
  foreign_key :job_id, :jobs, null: false, on_delete: :restrict
  foreign_key :user_id, :users, null: false, on_delete: :restrict
  String :introduction, text: true, null: false
  String :portfolio_url, null: false, default: ''
  String :status, null: false, default: 'received'
  DateTime :created_at, null: false
  unique [:job_id, :user_id]
end

saved_jobs_schema = proc do
  foreign_key :job_id, :jobs, null: false, on_delete: :cascade
  foreign_key :user_id, :users, null: false, on_delete: :cascade
  primary_key [:job_id, :user_id]
end

sessions_schema = proc do
  String :token_digest, primary_key: true
  foreign_key :user_id, :users, null: false, on_delete: :cascade
  DateTime :expires_at, null: false
end

uploads_schema = proc do
  String :id, primary_key: true
  String :content_type, null: false
  File :data, null: false
end

Sequel.migration do
  change do
    create_table(:users, &users_schema)
    create_table(:companies, &companies_schema)
    alter_table(:jobs, &jobs_changes)
    create_table(:skills, &skills_schema)
    create_table(:job_skills, &job_skills_schema)
    create_table(:applications, &applications_schema)
    create_table(:saved_jobs, &saved_jobs_schema)
    create_table(:sessions, &sessions_schema)
    create_table(:uploads, &uploads_schema)
  end
end
