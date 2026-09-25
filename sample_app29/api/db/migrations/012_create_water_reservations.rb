# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:water_reservations) do
      primary_key :id
      foreign_key :quota_id, :water_quotas, null: false
      foreign_key :assignment_id, :plot_assignments, null: false
      Integer :liters, null: false
      String :notes, text: true, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
