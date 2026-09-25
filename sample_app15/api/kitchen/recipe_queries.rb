# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp15
  # Recipe queries operations for kitchen.
  module Kitchen
    def self.recipe_row(key) = DB[:recipes][id: key] || (raise MK::NotFound, 'Recipe not found')

    def self.serialize(row, detail: false)
      value = row.reject { |key, _| key == :tags_json }.merge(tags: JSON.parse(row[:tags_json]))
      if detail
        value[:ingredients] = DB[:recipe_ingredients].where(recipe_id: row[:id]).order(:position).all.map { |x| x.merge(name: DB[:ingredients][id: x[:ingredient_id]][:name]) }
        value[:steps] = DB[:steps].where(recipe_id: row[:id]).order(:position).all
      end
      value
    end

    def self.recipes(request)
      input = request.input.permit(q: String, tag: String, max_minutes: [String, Integer], limit: [String, Integer], offset: [String, Integer])
      dataset = recipe_scope(input)
      page = request.page
      { recipes: dataset.order(Sequel.desc(:id)).limit(page[:limit], page[:offset]).all.map { |row| serialize(row) }, total: dataset.count }
    end

    def self.recipe_scope(input)
      dataset = DB[:recipes]
      query = input.fetch(:q, '').strip[0, 100]
      dataset = dataset.where(Sequel.ilike(:title, "%#{dataset.escape_like(query)}%")) unless query.empty?
      tag = input[:tag]
      dataset = dataset.where(Sequel.like(:tags_json, "%\"#{tag}\"%")) if TAGS.include?(tag)
      return dataset if input[:max_minutes].to_s.empty?

      minutes = maximum_minutes(input[:max_minutes])
      dataset.where { prep_minutes <= minutes }
    end

    def self.maximum_minutes(value)
      minutes = Integer(value)
      raise MK::BadRequest, 'Minutes must be a positive integer' unless (1..1440).cover?(minutes)

      minutes
    rescue ArgumentError, TypeError
      raise MK::BadRequest, 'Minutes must be a positive integer'
    end

    def self.show(request)
      row = recipe_row(id(request))
      value = serialize(row, detail: true)
      input = request.input.permit(servings: [Integer, String]); servings = begin
        Integer(input.fetch(:servings, row[:servings]))
      rescue StandardError
        nil
      end
      raise MK::BadRequest, 'Choose 1–100 servings' unless servings && (1..100).cover?(servings)

      value[:scaled_servings] = servings
      value[:ingredients].each { |x| x[:scaled_quantity] = (BigDecimal(x[:quantity].to_s) * servings / row[:servings]).round(3).to_f }
      { recipe: value }
    end
  end
end
