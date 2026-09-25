# frozen_string_literal: true

module SampleApp19
  # Handles observations requests for the index action.
  class ObservationsIndexController < MK::Controller
    route do |r|
      Domain.observations_index(r)
    end
  end
end
