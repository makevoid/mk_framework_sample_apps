# frozen_string_literal: true

module SampleApp15
  # Handles recipes requests for the index action.
  class RecipesIndexController < MK::Controller
    route do |r|
      Kitchen.recipes(r)
    end
  end
end
