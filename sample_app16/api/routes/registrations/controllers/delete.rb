# frozen_string_literal: true

module SampleApp16
  # Handles registrations requests for the delete action.
  class RegistrationsDeleteController < MK::Controller
    route do |r|
      Assembly.cancel(r)
    end
  end
end
