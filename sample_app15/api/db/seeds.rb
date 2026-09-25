# frozen_string_literal: true

require_relative '../app'
module SampleApp15
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    RECIPES = [["Lemon & chickpea orzo",
                "A bright, one-pan supper with silky orzo, tender chickpeas and a generous handful of greens. The kind of dinner that makes a Tuesday feel good.",
                4,
                25,
                "orzo",
                ["vegetarian", "quick"],
                [["orzo", 320, "g"], ["chickpeas", 400, "g"], ["spinach", 120, "g"], ["tomatoes", 200, "g"], ["lemon", 1, "piece"], ["olive oil", 2, "tbsp"]],
                ["Warm the olive oil in a wide pan. Add the tomatoes and cook until soft.",
                 "Stir in the orzo with enough water to cover. Simmer gently until tender, adding more water as needed.",
                 "Fold in the drained chickpeas and spinach. Cook until hot, finish with lemon and season to taste."]],
               ["Roasted tomato & bean soup",
                "Sweet roasted tomatoes meet creamy white beans in a comforting bowl. Make extra; tomorrow’s lunch is already looking good.",
                4,
                45,
                "soup",
                ["vegan", "freezer-friendly"],
                [["tomatoes", 800, "g"], ["white beans", 400, "g"], ["olive oil", 30, "ml"], ["basil", 10, "g"], ["bread", 4, "piece"]],
                ["Roast the tomatoes with olive oil at 200°C until soft and lightly caramelized, about 25 minutes.",
                 "Tip into a pan with the drained white beans and water to your preferred consistency. Simmer for 10 minutes.",
                 "Blend until creamy, season and scatter with basil. Serve with toasted bread."]],
               ["Roasted carrot & lentil salad",
                "Earthy lentils, sweet carrots and a lively lemon dressing. A generous salad with enough substance to be the whole meal.",
                2,
                35,
                "salad",
                ["vegan", "vegetarian"],
                [["lentils", 180, "g"], ["carrots", 400, "g"], ["lemon", 1, "piece"], ["olive oil", 3, "tbsp"], ["basil", 10, "g"]],
                ["Slice the carrots, toss with a little oil and roast at 200°C until golden and tender.",
                 "Simmer the lentils in water until tender, then drain well.",
                 "Whisk the remaining oil with lemon juice. Toss with the warm lentils and carrots, season and finish with basil."]]].freeze

    def self.run
      DB.transaction do
        seed_users
        %w[orzo chickpeas spinach tomatoes lemon olive\ oil white\ beans lentils carrots basil bread salt].each do |name|
          DB[:ingredients].insert(name: name) unless DB[:ingredients][name: name]
        end
        recipes = seed_recipes
        user = DB[:users][email: 'cook@pantry.test'][:id]
        seed_pantry(user)
        seed_meal_plan(user, recipes)
      end
    end

    def self.seed_users
      [['admin', 'The Pantry Table kitchen', 'admin155667', 'admin'], ['cook', 'Alex Morgan', 'cook155667', 'member']].each do |slug, name, password, role|
        unless DB[:users][email: "#{slug}@pantry.test"]
          DB[:users].insert(name: name, email: "#{slug}@pantry.test", password_hash: Auth.hash_password(password), role: role, created_at: Time.now.utc)
        end
      end
    end

    def self.seed_recipes
      owner = DB[:users][email: 'admin@pantry.test'][:id]
      recipes = RECIPES
      recipes.each { |record| seed_recipe(record, owner) }
    end

    def self.seed_pantry(user)
      return if DB[:pantry_entries].where(user_id: user).any?

      [['olive oil', 100, 'ml'], ['tomatoes', 0.5, 'kg'], ['lentils', 250, 'g']].each do |name, q, unit|
        DB[:pantry_entries].insert(user_id: user, ingredient_id: DB[:ingredients][name: name][:id], quantity: q, unit: unit)
      end
    end

    def self.seed_meal_plan(user, recipes)
      return if DB[:planned_meals].where(user_id: user).any?

      monday = Date.today - ((Date.today.wday + 6) % 7)
      recipes.each_with_index do |row, i|
        DB[:planned_meals].insert(user_id: user, recipe_id: DB[:recipes][title: row.first][:id], date: monday + i, meal: 'dinner', servings: 2)
      end
    end

    def self.seed_recipe(record, owner)
      title, description, servings, minutes, image, tags, ingredients, steps = record
      return if DB[:recipes][title: title]

      key = DB[:recipes].insert(title: title, description: description, servings: servings, prep_minutes: minutes, image_url: image, tags_json: JSON.generate(tags),
                                version: 1, user_id: owner,

                                created_at: Time.now.utc, updated_at: Time.now.utc)
      ingredients.each_with_index do |(name, q, unit), i|
        DB[:recipe_ingredients].insert(recipe_id: key, ingredient_id: DB[:ingredients][name: name][:id], quantity: q, unit: unit, position: i)
      end
      steps.each_with_index { |step, i| DB[:steps].insert(recipe_id: key, position: i, instruction: step) }
    end
  end
end
