# frozen_string_literal: true

module SampleApp13
  # Handles submissions requests for the create action.
  class SubmissionsCreateController < MK::Controller
    route do |r|
      Directory.submit(r)
    end
  end
end
