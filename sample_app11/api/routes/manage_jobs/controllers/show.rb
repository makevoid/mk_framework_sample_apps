# frozen_string_literal: true

module SampleApp11
  # Handles manage jobs requests for the show action.
  class ManageJobsShowController < MK::Controller
    route do |r|
      user = Auth.require_user!(r, 'employer', 'admin')
      job = Board.managed_jobs(user)[id: r.path_params[:id]] or raise MK::NotFound
      { job: Board.job_hash(job, user: user, private: true) }
    end
  end
end
