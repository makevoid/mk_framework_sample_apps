# frozen_string_literal: true

module SampleApp15
  # Handles planned meals requests for the create action.
  class PlannedMealsCreateController < MK::Controller
    route do |r|
      Kitchen.plan_meal(r)
    end
  end
end
