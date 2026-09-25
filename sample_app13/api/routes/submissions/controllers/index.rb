# frozen_string_literal: true

module SampleApp13
  # Handles submissions requests for the index action.
  class SubmissionsIndexController < MK::Controller
    route do |r|
      Directory.submissions(r)
    end
  end
end
