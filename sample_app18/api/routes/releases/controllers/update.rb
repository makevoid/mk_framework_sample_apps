# frozen_string_literal: true

module SampleApp18
  # Handles releases requests for the update action.
  class ReleasesUpdateController < MK::Controller
    route do |r|
      Domain.releases_update(r)
    end
  end
end
