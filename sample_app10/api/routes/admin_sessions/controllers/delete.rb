# frozen_string_literal: true

module SampleApp10
  # Handles admin sessions requests for the delete action.
  class AdminSessionsDeleteController < MK::Controller
    route do |r|
      AdminAuth.logout(r)
    end
  end
end
