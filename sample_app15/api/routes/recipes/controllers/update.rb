# frozen_string_literal: true

module SampleApp15
  # Handles recipes requests for the update action.
  class RecipesUpdateController < MK::Controller
    route do |r|
      Kitchen.write_recipe(r)
    end
  end
end
