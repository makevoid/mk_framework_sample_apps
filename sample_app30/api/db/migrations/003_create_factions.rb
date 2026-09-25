# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:factions) do
      primary_key :id
      foreign_key :world_id, :worlds, null: false
      String :name, null: false
      String :description, text: true, null: false
      String :color, null: false
      String :crest, null: false
      DateTime :created_at, null: false
    end
  end
end
