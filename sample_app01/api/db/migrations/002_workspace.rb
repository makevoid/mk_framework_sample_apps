# frozen_string_literal: true

Sequel.migration do
  change do
    alter_table :todos do
      add_column :scheduled_on, String, default: '', null: false
      add_column :daypart, String, default: 'Anytime', null: false
      add_column :minutes, Integer, default: 25, null: false
    end
  end
end
