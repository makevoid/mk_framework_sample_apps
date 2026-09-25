# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :lineup_entries do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      foreign_key :fixture_id, :fixtures, null: false
      foreign_key :membership_id, :memberships, null: false
      index [:fixture_id, :membership_id], unique: true
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
