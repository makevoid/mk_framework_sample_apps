# frozen_string_literal: true

Sequel.migration do
  change do
    alter_table :cards do
      add_column :deliverable, String, default: 'Design', null: false
      add_column :due_on, String, default: '', null: false
      add_column :blocker, String, default: '', null: false
      add_column :brief_ready, TrueClass, default: false, null: false
      add_column :proof_ready, TrueClass, default: false, null: false
      add_column :approved, TrueClass, default: false, null: false
    end
  end
end
