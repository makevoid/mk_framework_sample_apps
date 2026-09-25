# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:equivalence_proposals) do
      primary_key :id
      foreign_key :site_id, :sites, null: false
      foreign_key :left_id, :contexts, null: false
      foreign_key :right_id, :contexts, null: false
      String :reason, null: false
      String :status, null: false, default: 'pending'
      DateTime :created_at, null: false
    end
  end
end
