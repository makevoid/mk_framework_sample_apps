# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:rotation_rules) do
      primary_key :id
      foreign_key :garden_id, :gardens, null: false
      foreign_key :from_family_id, :crop_families, null: false
      foreign_key :to_family_id, :crop_families, null: false
      String :severity, null: false
      String :reason, text: true, null: false
      Integer :version, null: false, default: 1
      unique [:garden_id, :from_family_id, :to_family_id]
      DateTime :created_at, null: false
    end
  end
end
