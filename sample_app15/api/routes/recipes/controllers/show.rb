# frozen_string_literal: true

module SampleApp15
  # Handles recipes requests for the show action.
  class RecipesShowController < MK::Controller
    route do |r|
      Kitchen.show(r)
    end
  end
end
