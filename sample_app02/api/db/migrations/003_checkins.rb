# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :checkins do
      primary_key :id
      foreign_key :todo_id, :todos, null: false, on_delete: :cascade
      String :day, null: false
      DateTime :created_at, null: false
      index [:todo_id, :day], unique: true
      index :day
    end
  end
end
