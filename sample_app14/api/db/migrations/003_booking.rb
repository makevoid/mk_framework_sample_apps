# frozen_string_literal: true

resources_changes = proc do
  add_column :active, TrueClass, null: false, default: true
  add_column :version, Integer, null: false, default: 1
end

opening_hours_schema = proc do
  primary_key :id
  foreign_key :resource_id, :resources, null: false, on_delete: :cascade
  Integer :weekday, null: false
  Integer :opens, null: false
  Integer :closes, null: false
  unique [:resource_id, :weekday]
  check { (weekday >= 0) & (weekday <= 6) & (opens >= 0) & (closes <= 1440) & (opens < closes) }
end

bookings_schema = proc do
  primary_key :id
  foreign_key :resource_id, :resources, null: false, on_delete: :restrict
  foreign_key :user_id, :users, null: false, on_delete: :restrict
  DateTime :starts_at, null: false
  DateTime :ends_at, null: false
  String :purpose, null: false
  String :status, null: false, default: 'confirmed'
  DateTime :created_at, null: false
  DateTime :cancelled_at
  index [:resource_id, :status, :starts_at, :ends_at]
  check { starts_at < ends_at }
end

blocks_schema = proc do
  primary_key :id
  foreign_key :resource_id, :resources, null: false, on_delete: :cascade
  DateTime :starts_at, null: false
  DateTime :ends_at, null: false
  String :reason, null: false
  check { starts_at < ends_at }
  index [:resource_id, :starts_at, :ends_at]
end

Sequel.migration do
  change do
    alter_table(:resources, &resources_changes)
    create_table(:opening_hours, &opening_hours_schema)
    create_table(:bookings, &bookings_schema)
    create_table(:blocks, &blocks_schema)
  end
end
