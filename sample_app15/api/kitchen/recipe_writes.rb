# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp15
  # Recipe writes operations for kitchen.
  module Kitchen
    def self.write_recipe(request, create: false)
      user = Auth.require_user!(request)
      input = request.input.permit(title: String, description: String, servings: Integer, prep_minutes: Integer, image_url: String,
                                   tags: Array, ingredients: Array, steps: Array, version: Integer)
      result = DB.transaction(mode: :immediate) do
        old = create ? {} : recipe_row(id(request))
        authorize_recipe_edit!(old, input, user) unless create
        attrs = recipe_attributes(old, input, user)
        rows, instructions = recipe_details(input)
        key = store_recipe(old, attrs, user)
        replace_recipe_details(key, rows, instructions)
        serialize(recipe_row(key), detail: true)
      end
      { recipe: result }
    end

    def self.authorize_recipe_edit!(old, input, user)
      raise MK::Forbidden, 'Only the author can edit this recipe' if old[:user_id] != user[:id] && user[:role] != 'admin'
      raise MK::Conflict, 'Recipe changed. Reload before saving.' if input[:version] != old[:version]
    end

    def self.recipe_attributes(old, input, user)
      attrs = old.merge(input.to_h).slice(:title, :description, :servings, :prep_minutes, :image_url)
      validate_recipe_fields!(attrs)
      image = recipe_image(attrs, old, user)
      tags = input.fetch(:tags, old.empty? ? [] : JSON.parse(old[:tags_json]))
      raise MK::ValidationError, 'Choose tags from the catalog' unless tags.size <= 5 && tags.all? { |tag| TAGS.include?(tag) }

      attrs.merge(image_url: image, tags_json: JSON.generate(tags.uniq), version: old.empty? ? 1 : old[:version] + 1, updated_at: Time.now.utc)
    end

    def self.store_recipe(old, attrs, user)
      return DB[:recipes].insert(attrs.merge(user_id: user[:id], created_at: Time.now.utc)) if old.empty?

      DB[:recipes].where(id: old[:id]).update(attrs)
      old[:id]
    end

    def self.replace_recipe_details(key, rows, instructions)
      DB[:recipe_ingredients].where(recipe_id: key).delete
      DB[:steps].where(recipe_id: key).delete
      rows.each { |row| DB[:recipe_ingredients].insert(row.merge(recipe_id: key)) }
      instructions.each { |row| DB[:steps].insert(row.merge(recipe_id: key)) }
    end

    def self.delete_recipe(request)
      user = Auth.require_user!(request)
      row = DB.transaction(mode: :immediate) do
        row = recipe_row(id(request))
        raise MK::Forbidden unless row[:user_id] == user[:id] || user[:role] == 'admin'
        raise MK::Conflict, 'This recipe is in a meal plan. Remove planned meals before deleting it.' if DB[:planned_meals].where(recipe_id: row[:id]).any?

        DB[:recipes].where(id: row[:id]).delete
        row
      end
      { recipe: serialize(row) }
    end
  end
end
