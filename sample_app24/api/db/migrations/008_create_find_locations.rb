# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:find_locations) do
      primary_key :id
      foreign_key :find_id, :finds, null: false
      foreign_key :context_id, :contexts, null: false
      Float :x, null: false
      Float :y, null: false
      Float :depth, null: false
      String :reason, null: false
      DateTime :created_at, null: false
    end
  end
end
