# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :competitions do
      primary_key :id
      String :name, null: false
      String :season, null: false, default: '2026 / 27'
      Integer :win_points, null: false, default: 3
      Integer :draw_points, null: false, default: 1
      String :status, null: false, default: 'planning'
      String :tie_order, text: true, null: false, default: '[]'
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
