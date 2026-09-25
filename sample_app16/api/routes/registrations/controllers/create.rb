# frozen_string_literal: true

module SampleApp16
  # Handles registrations requests for the create action.
  class RegistrationsCreateController < MK::Controller
    route do |r|
      Assembly.register(r)
    end
  end
end
