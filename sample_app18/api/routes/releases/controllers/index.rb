# frozen_string_literal: true

module SampleApp18
  # Handles releases requests for the index action.
  class ReleasesIndexController < MK::Controller
    route do |r|
      Domain.releases_index(r)
    end
  end
end
