# frozen_string_literal: true

module SampleApp19
  # Handles observations requests for the delete action.
  class ObservationsDeleteController < MK::Controller
    route do |r|
      Domain.observations_delete(r)
    end
  end
end
