# frozen_string_literal: true

require 'date'
require 'bigdecimal'
module SampleApp15
  # Manages recipes, pantry entries, meal planning, and shopping quantities.
  module Kitchen
    # Conversion is explicit: no mass/volume or ingredient density guesses.
    UNITS = { 'g' => ['g', 1], 'kg' => ['g', 1000], 'ml' => ['ml', 1], 'l' => ['ml', 1000], 'tsp' => ['ml', 5], 'tbsp' => ['ml', 15], 'piece' => ['piece', 1] }.freeze
    MEALS = %w[breakfast lunch dinner].freeze
    TAGS = %w[vegetarian vegan quick freezer-friendly breakfast].freeze
    def self.id(request) = Integer(request.path_params.fetch(:id))

    def self.date(value)
      raise MK::BadRequest, 'Use a date in YYYY-MM-DD format' unless /\A\d{4}-\d{2}-\d{2}\z/.match?(value.to_s)

      Date.iso8601(value)
    rescue Date::Error
      raise MK::BadRequest, 'Choose a valid date'
    end

    def self.quantity(value)
      unless value.is_a?(Numeric) && value.finite? && value.positive? && value <= 100_000
        raise MK::ValidationError, 'Quantity must be a finite number greater than zero, up to 100000'
      end

      value.to_f
    end

    def self.catalog(request)
      { ingredients: DB[:ingredients].order(:name).all, units: UNITS.keys, tags: TAGS, meals: MEALS, today: Date.today.to_s }
    end

    def self.ingredient(request)
      Auth.require_user!(request)
      name = request.input.permit(name: String).fetch(:name, '').strip.downcase
      raise MK::ValidationError, 'Use an ingredient name of 2–80 characters' unless (2..80).cover?(name.length)

      key = DB[:ingredients].insert(name: name)
      { ingredient: DB[:ingredients][id: key] }
    rescue Sequel::UniqueConstraintViolation
      raise MK::Conflict, 'That ingredient is already in the catalog'
    end
  end
end

require_relative 'kitchen/recipe_queries'
require_relative 'kitchen/recipe_writes'
require_relative 'kitchen/recipe_validation'
require_relative 'kitchen/pantry'
require_relative 'kitchen/planning'
require_relative 'kitchen/shopping'
