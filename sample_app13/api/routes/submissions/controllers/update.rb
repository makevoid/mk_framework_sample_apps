# frozen_string_literal: true

module SampleApp13
  # Handles submissions requests for the update action.
  class SubmissionsUpdateController < MK::Controller
    route do |r|
      Directory.review(r)
    end
  end
end
