# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:scenarios) do
      primary_key :id
      foreign_key :game_id, :games, null: false
      String :title, null: false
      String :description, text: true, null: false
      Integer :seat_count, null: false
      String :requirements, text: true, null: false
      Integer :version, null: false, default: 1
      DateTime :created_at, null: false
    end
  end
end
