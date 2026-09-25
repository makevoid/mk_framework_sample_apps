# frozen_string_literal: true

module SampleApp11
  # Handles saved jobs requests for the delete action.
  class SavedJobsDeleteController < MK::Controller
    route do |r|
      user = Auth.require_user!(r, 'candidate')
      DB[:saved_jobs].where(job_id: r.path_params[:id], user_id: user[:id]).delete
      { saved: false }
    end
  end
end
