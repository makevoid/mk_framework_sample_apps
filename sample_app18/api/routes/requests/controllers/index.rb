# frozen_string_literal: true

module SampleApp18
  # Handles requests requests for the index action.
  class RequestsIndexController < MK::Controller
    route do |r|
      Domain.requests_index(r)
    end
  end
end
