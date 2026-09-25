# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp15
  # Recipe validation operations for kitchen.
  module Kitchen
    def self.validate_recipe_fields!(attrs)
      lengths = { title: 2..120, description: 10..5000 }
      valid = lengths.all? { |key, range| range.cover?(attrs.fetch(key, '').strip.length) }
      valid &&= (1..100).cover?(attrs[:servings].to_i) && (1..1440).cover?(attrs[:prep_minutes].to_i)
      return if valid

      raise MK::ValidationError, 'Enter a title (2–120), description (10–5000), servings (1–100) and preparation time (1–1440 minutes)'
    end

    def self.recipe_image(attrs, old, user)
      image = attrs.fetch(:image_url, 'orzo')
      valid = %w[orzo soup salad hero].include?(image) || DB[:uploads][id: image.delete_prefix('/uploads/'), user_id: user[:id]]
      valid ||= !old.empty? && image == old[:image_url]
      raise MK::ValidationError, 'Choose a local photograph or upload one' unless valid

      image
    end

    def self.recipe_details(input)
      ingredients = input[:ingredients]
      steps = input[:steps]
      unless ingredients.is_a?(Array) && (1..40).cover?(ingredients.size) && steps.is_a?(Array) && (1..30).cover?(steps.size)
        raise MK::ValidationError, 'Add 1–40 ingredients and 1–30 preparation steps'
      end

      rows = ingredients.each_with_index.map { |ingredient, index| recipe_ingredient(ingredient, index) }
      instructions = steps.each_with_index.map { |step, index| recipe_instruction(step, index) }
      [rows, instructions]
    end

    def self.recipe_ingredient(ingredient, index)
      valid = ingredient.is_a?(Hash) && ingredient['ingredient_id'].is_a?(Integer)
      valid &&= DB[:ingredients][id: ingredient['ingredient_id']] && UNITS.key?(ingredient['unit'])
      raise MK::ValidationError, 'Select a catalog ingredient and a supported unit' unless valid

      { ingredient_id: ingredient['ingredient_id'], quantity: quantity(ingredient['quantity']), unit: ingredient['unit'], position: index }
    end

    def self.recipe_instruction(step, index)
      raise MK::ValidationError, 'Every step needs 2–2000 characters' unless step.is_a?(String) && (2..2000).cover?(step.strip.length)

      { position: index, instruction: step.strip }
    end
  end
end
