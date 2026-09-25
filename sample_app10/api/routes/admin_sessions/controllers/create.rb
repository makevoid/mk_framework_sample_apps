# frozen_string_literal: true

module SampleApp10
  # Handles admin sessions requests for the create action.
  class AdminSessionsCreateController < MK::Controller
    route do |r|
      AdminAuth.login(r, r.input.permit(password: String).fetch(:password, ''))
    end
  end
end
