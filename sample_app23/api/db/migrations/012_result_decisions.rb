# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :result_decisions do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      foreign_key :result_submission_id, :result_submissions, null: false
      String :reviewer, null: false
      String :reason, text: true, null: false
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
