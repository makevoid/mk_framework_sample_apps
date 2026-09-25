# frozen_string_literal: true

module SampleApp15
  # Handles planned meals requests for the update action.
  class PlannedMealsUpdateController < MK::Controller
    route do |r|
      Kitchen.plan_meal(r, update: true)
    end
  end
end
