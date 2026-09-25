# frozen_string_literal: true

module SampleApp10
  # Handles admin sessions requests for the index action.
  class AdminSessionsIndexController < MK::Controller
    route do |r|
      { authenticated: true }
    end
  end
end
