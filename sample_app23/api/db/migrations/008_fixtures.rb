# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :fixtures do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      foreign_key :stage_id, :stages, null: false
      foreign_key :home_team_id, :teams, null: false
      foreign_key :away_team_id, :teams, null: false
      foreign_key :venue_id, :venues, null: false
      Integer :round, null: false
      DateTime :starts_at, null: false
      DateTime :ends_at, null: false
      String :status, null: false, default: 'draft'
      index [:stage_id, :round]
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
