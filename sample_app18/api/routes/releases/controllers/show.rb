# frozen_string_literal: true

module SampleApp18
  # Handles releases requests for the show action.
  class ReleasesShowController < MK::Controller
    route do |r|
      Domain.releases_show(r)
    end
  end
end
