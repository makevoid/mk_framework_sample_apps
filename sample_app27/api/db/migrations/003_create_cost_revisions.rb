# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:cost_revisions) do
      primary_key :id
      foreign_key :project_id, :project_proposals, null: false
      Integer :amount_cents, null: false
      String :notes, text: true, null: false
      DateTime :created_at, null: false
    end
  end
end
