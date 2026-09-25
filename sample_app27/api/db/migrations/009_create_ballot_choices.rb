# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:ballot_choices) do
      primary_key :id
      foreign_key :ballot_id, :submitted_ballots, null: false
      foreign_key :project_id, :project_proposals, null: false
      unique [:ballot_id, :project_id]
      DateTime :created_at, null: false
    end
  end
end
