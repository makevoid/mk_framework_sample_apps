# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :encounters do
      primary_key :id
      foreign_key :visit_id, :visits, null: false
      foreign_key :site_id, :sites, null: false
      String :title, null: false
      Integer :occurred_minute, null: false
      Integer :count, null: true
      String :notes, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
