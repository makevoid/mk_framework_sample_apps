# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :competition_reviews do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      foreign_key :fixture_id, :fixtures, null: false
      Integer :home_score, null: false
      Integer :away_score, null: false
      foreign_key :winner_team_id, :teams
      String :reason, text: true, null: false
      String :status, null: false, default: 'pending'
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
