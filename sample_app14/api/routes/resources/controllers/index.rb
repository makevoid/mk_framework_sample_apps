# frozen_string_literal: true

module SampleApp14
  # Handles resources requests for the index action.
  class ResourcesIndexController < MK::Controller
    route do |r|
      Booking.list(r)
    end
  end
end
