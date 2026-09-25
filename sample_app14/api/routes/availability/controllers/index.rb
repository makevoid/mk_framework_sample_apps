# frozen_string_literal: true

module SampleApp14
  # Handles availability requests for the index action.
  class AvailabilityIndexController < MK::Controller
    route do |r|
      Booking.availability(r)
    end
  end
end
