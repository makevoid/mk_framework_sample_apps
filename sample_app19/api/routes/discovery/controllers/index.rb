# frozen_string_literal: true

module SampleApp19
  # Handles discovery requests for the index action.
  class DiscoveryIndexController < MK::Controller
    route do |r|
      Domain.discovery_index(r)
    end
  end
end
