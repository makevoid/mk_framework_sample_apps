# frozen_string_literal: true

module SampleApp19
  # Handles observations requests for the update action.
  class ObservationsUpdateController < MK::Controller
    route do |r|
      Domain.observations_update(r)
    end
  end
end
