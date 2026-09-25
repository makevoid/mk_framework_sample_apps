# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:planting_plans) do
      primary_key :id
      foreign_key :assignment_id, :plot_assignments, null: false
      foreign_key :family_id, :crop_families, null: false
      String :notes, text: true, null: false
      String :warning_ack, text: true, null: false, default: ''
      Integer :version, null: false, default: 1
      unique [:assignment_id]
      DateTime :created_at, null: false
    end
  end
end
