# frozen_string_literal: true

module SampleApp18
  # Handles sessions requests for the index action.
  class SessionsIndexController < MK::Controller
    route do |r|
      { user: Auth.user(r) && Auth.public_user(Auth.user(r)) }
    end
  end
end
