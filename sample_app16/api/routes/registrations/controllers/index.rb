# frozen_string_literal: true

module SampleApp16
  # Handles registrations requests for the index action.
  class RegistrationsIndexController < MK::Controller
    route do |r|
      Assembly.registrations(r)
    end
  end
end
