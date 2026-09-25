# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:eligibility_decisions) do
      primary_key :id
      foreign_key :project_id, :project_proposals, null: false
      String :decision, null: false
      String :reason, text: true, null: false
      DateTime :created_at, null: false
    end
  end
end
