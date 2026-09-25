# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :memberships do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      foreign_key :team_id, :teams, null: false
      foreign_key :player_id, :players, null: false
      Integer :shirt_number, null: false
      index [:competition_id, :player_id], unique: true
      index [:team_id, :shirt_number], unique: true
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
