# frozen_string_literal: true

module SampleApp11
  # Handles saved jobs requests for the index action.
  class SavedJobsIndexController < MK::Controller
    route do |r|
      Board.list(r, saved: true)
    end
  end
end
