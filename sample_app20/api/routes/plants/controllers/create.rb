# frozen_string_literal: true

module SampleApp20
  # Handles plants requests for the create action.
  class PlantsCreateController < MK::Controller
    route do |r|
      Domain.plants_create(r)
    end
  end
end
