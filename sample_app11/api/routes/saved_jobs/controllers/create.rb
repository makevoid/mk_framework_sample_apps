# frozen_string_literal: true

module SampleApp11
  # Handles saved jobs requests for the create action.
  class SavedJobsCreateController < MK::Controller
    route do |r|
      user = Auth.require_user!(r, 'candidate')
      job_id = r.input.permit(job_id: Integer)[:job_id]
      raise MK::NotFound unless Job.live[id: job_id]

      DB[:saved_jobs].insert_conflict.insert(job_id: job_id, user_id: user[:id])
      { saved: true }
    end
  end
end
