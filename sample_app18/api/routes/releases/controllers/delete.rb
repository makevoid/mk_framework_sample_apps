# frozen_string_literal: true

module SampleApp18
  # Handles releases requests for the delete action.
  class ReleasesDeleteController < MK::Controller
    route do |r|
      Domain.releases_delete(r)
    end
  end
end
