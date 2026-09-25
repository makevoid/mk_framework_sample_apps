# frozen_string_literal: true

module SampleApp18
  # Handles requests requests for the create action.
  class RequestsCreateController < MK::Controller
    route do |r|
      Domain.requests_create(r)
    end
  end
end
