# frozen_string_literal: true

module SampleApp11
  # Handles applications requests for the update action.
  class ApplicationsUpdateController < MK::Controller
    route do |r|
      user = Auth.require_user!(r, 'employer', 'admin')
      application = Board.application_scope(user)[id: r.path_params[:id]] or raise MK::NotFound
      status = r.input.permit(status: String)[:status]
      raise MK::BadRequest, 'Invalid application status' unless %w[received reviewing shortlisted rejected].include?(status)

      DB[:applications].where(id: application[:id]).update(status: status)
      { application: Board.application_hash(application.merge(status: status)) }
    end
  end
end
