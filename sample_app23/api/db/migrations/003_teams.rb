# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :teams do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      String :name, null: false
      String :code, null: false
      String :color, null: false, default: '#b9ed58'
      String :home, null: false, default: ''
      index [:competition_id, :name], unique: true
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
