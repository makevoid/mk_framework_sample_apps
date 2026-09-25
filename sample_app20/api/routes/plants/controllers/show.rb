# frozen_string_literal: true

module SampleApp20
  # Handles plants requests for the show action.
  class PlantsShowController < MK::Controller
    route do |r|
      Domain.plants_show(r)
    end
  end
end
