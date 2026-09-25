# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :entries do
      primary_key :id
      String :title, null: false
      String :slug, null: false
      String :summary, null: false, text: true
      String :body, null: false, text: true
      String :kind, null: false
      String :status, null: false
      String :cover, null: false
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
