# frozen_string_literal: true

module SampleApp15
  # Handles ingredients requests for the create action.
  class IngredientsCreateController < MK::Controller
    route do |r|
      Kitchen.ingredient(r)
    end
  end
end
