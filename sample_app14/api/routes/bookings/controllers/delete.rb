# frozen_string_literal: true

module SampleApp14
  # Handles bookings requests for the delete action.
  class BookingsDeleteController < MK::Controller
    route do |r|
      Booking.cancel(r)
    end
  end
end
