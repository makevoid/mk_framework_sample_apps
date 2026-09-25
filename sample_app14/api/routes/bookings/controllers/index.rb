# frozen_string_literal: true

module SampleApp14
  # Handles bookings requests for the index action.
  class BookingsIndexController < MK::Controller
    route do |r|
      Booking.bookings(r)
    end
  end
end
