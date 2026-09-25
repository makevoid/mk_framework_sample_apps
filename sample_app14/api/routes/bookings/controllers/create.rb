# frozen_string_literal: true

module SampleApp14
  # Handles bookings requests for the create action.
  class BookingsCreateController < MK::Controller
    route do |r|
      Booking.book(r)
    end
  end
end
