# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :jobs do
      primary_key :id
      String :title, null: false
      String :description, null: false, text: true
      String :role, null: false
      String :seniority, null: false
      String :location, null: false
      String :remote_policy, null: false
      String :employment_type, null: false
      Integer :salary_min, null: false
      Integer :salary_max, null: false
      String :currency, null: false
      String :status, null: false
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
