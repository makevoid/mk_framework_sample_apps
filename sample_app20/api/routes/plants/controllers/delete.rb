# frozen_string_literal: true

module SampleApp20
  # Handles plants requests for the delete action.
  class PlantsDeleteController < MK::Controller
    route do |r|
      Domain.plants_delete(r)
    end
  end
end
