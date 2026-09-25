# frozen_string_literal: true

Sequel.migration do
  change do
    alter_table :todos do
      add_column :weekly_goal, Integer, default: 3, null: false
      add_column :cue, String, default: '', null: false
    end
  end
end
