# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :bracket_slots do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      foreign_key :stage_id, :stages, null: false
      Integer :round, null: false
      Integer :position, null: false
      foreign_key :fixture_id, :fixtures
      foreign_key :home_source_id, :fixtures
      foreign_key :away_source_id, :fixtures
      index [:stage_id, :round, :position], unique: true
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
