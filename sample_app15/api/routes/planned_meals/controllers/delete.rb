# frozen_string_literal: true

module SampleApp15
  # Handles planned meals requests for the delete action.
  class PlannedMealsDeleteController < MK::Controller
    route do |r|
      Kitchen.unplan(r)
    end
  end
end
