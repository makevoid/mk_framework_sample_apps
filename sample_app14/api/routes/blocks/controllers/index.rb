# frozen_string_literal: true

module SampleApp14
  # Handles blocks requests for the index action.
  class BlocksIndexController < MK::Controller
    route do |r|
      Booking.blocks(r)
    end
  end
end
