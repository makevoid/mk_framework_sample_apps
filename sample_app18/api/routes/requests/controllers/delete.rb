# frozen_string_literal: true

module SampleApp18
  # Handles requests requests for the delete action.
  class RequestsDeleteController < MK::Controller
    route do |r|
      Domain.requests_delete(r)
    end
  end
end
