# frozen_string_literal: true

Sequel.migration do
  change do
    alter_table :todos do
      add_column :impact, Integer, default: 3, null: false
      add_column :effort, Integer, default: 3, null: false
      add_column :confidence, Integer, default: 50, null: false
      add_column :hypothesis, String, text: true, default: '', null: false
    end
  end
end
