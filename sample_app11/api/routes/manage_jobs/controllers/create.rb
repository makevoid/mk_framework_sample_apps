# frozen_string_literal: true

module SampleApp11
  # Handles manage jobs requests for the create action.
  class ManageJobsCreateController < MK::Controller
    route do |r|
      Board.save_job(r)
    end
  end
end
