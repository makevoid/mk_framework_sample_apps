# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:feeding_rules) do
      primary_key :id
      foreign_key :world_id, :worlds, null: false
      foreign_key :consumer_id, :species, null: false
      foreign_key :prey_id, :species, null: false
      Integer :demand, null: false
      Integer :version, null: false, default: 1
      unique [:consumer_id]
      DateTime :created_at, null: false
    end
  end
end
