# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:allocation_entries) do
      primary_key :id
      foreign_key :count_id, :count_runs, null: false
      foreign_key :project_id, :project_proposals, null: false
      Integer :rank, null: false
      Integer :approvals, null: false
      Integer :cost_cents, null: false
      Integer :before_cents, null: false
      Integer :after_cents, null: false
      TrueClass :funded, null: false
      String :reason, null: false
      unique [:count_id, :project_id]
      DateTime :created_at, null: false
    end
  end
end
