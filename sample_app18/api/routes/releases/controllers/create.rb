# frozen_string_literal: true

module SampleApp18
  # Handles releases requests for the create action.
  class ReleasesCreateController < MK::Controller
    route do |r|
      Domain.releases_create(r)
    end
  end
end
