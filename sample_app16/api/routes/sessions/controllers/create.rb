# frozen_string_literal: true

module SampleApp16
  # Handles sessions requests for the create action.
  class SessionsCreateController < MK::Controller
    route do |r|
      Auth.login(r)
    end
  end
end
