# frozen_string_literal: true

module SampleApp11
  # Handles manage jobs requests for the index action.
  class ManageJobsIndexController < MK::Controller
    route do |r|
      Board.list(r, manage: true)
    end
  end
end
