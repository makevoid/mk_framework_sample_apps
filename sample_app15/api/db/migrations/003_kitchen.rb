# frozen_string_literal: true

recipes_changes = proc do
  add_foreign_key :user_id, :users, on_delete: :restrict
  add_column :tags_json, String, text: true, null: false, default: '[]'
  add_column :version, Integer, null: false, default: 1
end

ingredients_schema = proc do
  primary_key :id
  String :name, null: false, unique: true
end

recipe_ingredients_schema = proc do
  primary_key :id
  foreign_key :recipe_id, :recipes, null: false, on_delete: :cascade
  foreign_key :ingredient_id, :ingredients, null: false, on_delete: :restrict
  Float :quantity, null: false
  String :unit, null: false
  Integer :position, null: false
  check(Sequel.lit('quantity > 0'))
  unique [:recipe_id, :position]
end

steps_schema = proc do
  primary_key :id
  foreign_key :recipe_id, :recipes, null: false, on_delete: :cascade
  Integer :position, null: false
  String :instruction, text: true, null: false
  unique [:recipe_id, :position]
end

pantry_entries_schema = proc do
  primary_key :id
  foreign_key :user_id, :users, null: false, on_delete: :cascade
  foreign_key :ingredient_id, :ingredients, null: false, on_delete: :restrict
  Float :quantity, null: false
  String :unit, null: false
  unique [:user_id, :ingredient_id, :unit]
  check { quantity >= 0 }
end

planned_meals_schema = proc do
  primary_key :id
  foreign_key :user_id, :users, null: false, on_delete: :cascade
  foreign_key :recipe_id, :recipes, null: false, on_delete: :restrict
  Date :date, null: false
  String :meal, null: false
  Integer :servings, null: false
  unique [:user_id, :date, :meal]
  check(Sequel.lit('servings > 0'))
end

Sequel.migration do
  change do
    alter_table(:recipes, &recipes_changes)
    create_table(:ingredients, &ingredients_schema)
    create_table(:recipe_ingredients, &recipe_ingredients_schema)
    create_table(:steps, &steps_schema)
    create_table(:pantry_entries, &pantry_entries_schema)
    create_table(:planned_meals, &planned_meals_schema)
  end
end
