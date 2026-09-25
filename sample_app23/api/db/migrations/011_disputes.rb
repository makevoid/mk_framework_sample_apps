# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :disputes do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      foreign_key :result_submission_id, :result_submissions, null: false
      String :reason, text: true, null: false
      String :status, null: false, default: 'open'
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
