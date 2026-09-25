# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :availability_windows do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      foreign_key :venue_id, :venues, null: false
      DateTime :starts_at, null: false
      DateTime :ends_at, null: false
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
