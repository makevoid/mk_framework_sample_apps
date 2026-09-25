# frozen_string_literal: true

module SampleApp9
  # Handles admin sessions requests for the create action.
  class AdminSessionsCreateController < MK::Controller
    route do |r|
      attributes = r.input.permit(password: String)
      AdminAuth.login(r, attributes.fetch(:password, ''))
    end
  end
end
