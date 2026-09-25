# frozen_string_literal: true

module SampleApp15
  # Handles recipes requests for the delete action.
  class RecipesDeleteController < MK::Controller
    route do |r|
      Kitchen.delete_recipe(r)
    end
  end
end
