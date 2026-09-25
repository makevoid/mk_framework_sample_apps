# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:ruleset_revisions) do
      primary_key :id
      foreign_key :game_id, :games, null: false
      String :title, null: false
      String :text, text: true, null: false
      String :scoring_label, null: false
      Integer :score_min, null: false
      Integer :score_max, null: false
      DateTime :created_at, null: false
    end
  end
end
