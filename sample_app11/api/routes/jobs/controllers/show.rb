# frozen_string_literal: true

module SampleApp11
  # Handles jobs requests for the show action.
  class JobsShowController < MK::Controller
    route do |r|
      job = Job.live[id: r.path_params[:id]] or raise MK::NotFound
      { job: Board.job_hash(job, user: Auth.user(r)) }
    end
  end
end
