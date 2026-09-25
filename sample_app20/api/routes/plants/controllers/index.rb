# frozen_string_literal: true

module SampleApp20
  # Handles plants requests for the index action.
  class PlantsIndexController < MK::Controller
    route do |r|
      Domain.plants_index(r)
    end
  end
end
