# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :venues do
      primary_key :id
      foreign_key :competition_id, :competitions, null: false
      String :name, null: false
      String :address, null: false, default: ''
      String :surface, null: false, default: 'Natural grass'
      Integer :version, null: false, default: 0
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
