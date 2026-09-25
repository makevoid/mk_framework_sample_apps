# frozen_string_literal: true

module SampleApp14
  # Handles blocks requests for the create action.
  class BlocksCreateController < MK::Controller
    route do |r|
      Booking.block(r)
    end
  end
end
