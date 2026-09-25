# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :task_states do
      primary_key :id
      foreign_key :interval_id, :interval_states, null: false
      String :task_key, null: false
      Integer :opening_remaining, null: false
      Integer :delivered, null: false
      Integer :remaining, null: false
      String :status, null: false
      String :reason, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      unique [:interval_id, :task_key]
    end
  end
end
