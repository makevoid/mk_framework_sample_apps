# frozen_string_literal: true

module SampleApp18
  # Handles requests requests for the show action.
  class RequestsShowController < MK::Controller
    route do |r|
      Domain.requests_show(r)
    end
  end
end
