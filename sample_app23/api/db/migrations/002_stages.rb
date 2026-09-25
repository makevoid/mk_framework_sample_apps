# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :stages do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      String :name, null: false
      String :kind, null: false, default: 'league'
      String :status, null: false, default: 'draft'
      index [:competition_id, :kind], unique: true
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
