# frozen_string_literal: true

module SampleApp19
  # Handles observations requests for the create action.
  class ObservationsCreateController < MK::Controller
    route do |r|
      Domain.observations_create(r)
    end
  end
end
