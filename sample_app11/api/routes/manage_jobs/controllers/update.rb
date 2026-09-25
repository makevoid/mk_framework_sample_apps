# frozen_string_literal: true

module SampleApp11
  # Handles manage jobs requests for the update action.
  class ManageJobsUpdateController < MK::Controller
    route do |r|
      Board.save_job(r, id: r.path_params[:id])
    end
  end
end
