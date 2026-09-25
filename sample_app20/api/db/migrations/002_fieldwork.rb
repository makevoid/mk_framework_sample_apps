# frozen_string_literal: true

plants_schema = proc do
  primary_key :id
  foreign_key :user_id, :users, null: false
  String :name, null: false
  String :species, null: false
  String :location, null: false
  String :light, null: false
  String :notes, text: true, null: false, default: ''
  String :image_url, null: false, default: 'monstera'
  Date :acquired_on, null: false
  Integer :water_every, null: false, default: 7
  Integer :feed_every, null: false, default: 30
  TrueClass :archived, null: false, default: false
  Integer :version, null: false, default: 1
  check(Sequel.lit('water_every > 0'))
  check(Sequel.lit('feed_every > 0'))
end

care_logs_schema = proc do
  primary_key :id
  foreign_key :plant_id, :plants, null: false, on_delete: :cascade
  String :kind, null: false
  Date :date, null: false
  String :notes, null: false, default: ''
  unique [:plant_id, :kind, :date]
end

growth_entries_schema = proc do
  primary_key :id
  foreign_key :plant_id, :plants, null: false, on_delete: :cascade
  Date :date, null: false
  String :title, null: false
  String :notes, text: true, null: false, default: ''
  String :image_url, null: false, default: ''
  Integer :height_cm
  Integer :version, null: false, default: 1
end

Sequel.migration do
  change do
    create_table(:plants, &plants_schema)
    create_table(:care_logs, &care_logs_schema)
    create_table(:growth_entries, &growth_entries_schema)
  end
end
