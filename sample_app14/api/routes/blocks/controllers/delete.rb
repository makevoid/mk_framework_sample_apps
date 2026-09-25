# frozen_string_literal: true

module SampleApp14
  # Handles blocks requests for the delete action.
  class BlocksDeleteController < MK::Controller
    route do |r|
      Booking.unblock(r)
    end
  end
end
