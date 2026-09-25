# frozen_string_literal: true

module SampleApp18
  # Handles requests requests for the update action.
  class RequestsUpdateController < MK::Controller
    route do |r|
      Domain.requests_update(r)
    end
  end
end
