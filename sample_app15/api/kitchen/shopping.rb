# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp15
  # Shopping operations for kitchen.
  module Kitchen
    def self.shopping(request)
      user = Auth.require_user!(request)
      first = week(request)
      DB.transaction do
        required = required_ingredients(user, first)
        stock = pantry_quantities(user)
        items = required.map { |(key, unit), amount| shopping_item(key, unit, amount, stock[[key, unit]]) }
        items.sort_by! { |item| [item[:name], item[:unit]] }
        { week: first.to_s, items: items, conversions: '1 kg = 1000 g · 1 l = 1000 ml · 1 tbsp = 15 ml · 1 tsp = 5 ml. Pieces, mass and volume stay separate.' }
      end
    end

    def self.required_ingredients(user, first)
      required = Hash.new { |hash, key| hash[key] = BigDecimal('0') }
      DB[:planned_meals].where(user_id: user[:id], date: first..(first + 6)).each do |meal|
        add_meal_ingredients(required, meal)
      end
      required
    end

    def self.add_meal_ingredients(required, meal)
      recipe = recipe_row(meal[:recipe_id])
      DB[:recipe_ingredients].where(recipe_id: recipe[:id]).each do |ingredient|
        base, factor = UNITS.fetch(ingredient[:unit])
        key = [ingredient[:ingredient_id], base]
        required[key] += BigDecimal(ingredient[:quantity].to_s) * factor * meal[:servings] / recipe[:servings]
      end
    end

    def self.pantry_quantities(user)
      stock = Hash.new { |hash, key| hash[key] = BigDecimal('0') }
      DB[:pantry_entries].where(user_id: user[:id]).each do |entry|
        base, factor = UNITS.fetch(entry[:unit])
        stock[[entry[:ingredient_id], base]] += BigDecimal(entry[:quantity].to_s) * factor
      end
      stock
    end

    def self.shopping_item(key, unit, amount, available)
      missing = [amount - available, BigDecimal('0')].max
      { id: "#{key}-#{unit}", ingredient_id: key, name: DB[:ingredients][id: key][:name], unit: unit,
        required: amount.round(3).to_f, in_pantry: available.round(3).to_f, to_buy: missing.round(3).to_f }
    end
  end
end
