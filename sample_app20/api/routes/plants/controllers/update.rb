# frozen_string_literal: true

module SampleApp20
  # Handles plants requests for the update action.
  class PlantsUpdateController < MK::Controller
    route do |r|
      Domain.plants_update(r)
    end
  end
end
