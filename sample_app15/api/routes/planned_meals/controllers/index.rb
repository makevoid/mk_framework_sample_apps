# frozen_string_literal: true

module SampleApp15
  # Handles planned meals requests for the index action.
  class PlannedMealsIndexController < MK::Controller
    route do |r|
      Kitchen.plan(r)
    end
  end
end
