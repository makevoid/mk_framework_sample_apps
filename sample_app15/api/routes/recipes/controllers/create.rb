# frozen_string_literal: true

module SampleApp15
  # Handles recipes requests for the create action.
  class RecipesCreateController < MK::Controller
    route do |r|
      Kitchen.write_recipe(r, create: true)
    end
  end
end
