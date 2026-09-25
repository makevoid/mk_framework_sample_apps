# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:revisions) do
      primary_key :id
      foreign_key :story_id, :stories, null: false
      Integer :number, null: false
      String :title, null: false
      String :standfirst, text: true, null: false, default: ''
      String :body, text: true, null: false
      String :status, null: false, default: 'draft'
      index [:story_id, :number], unique: true
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      DateTime :updated_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
