# frozen_string_literal: true

module SampleApp15
  # Handles sessions requests for the delete action.
  class SessionsDeleteController < MK::Controller
    route do |r|
      Auth.logout(r)
    end
  end
end
