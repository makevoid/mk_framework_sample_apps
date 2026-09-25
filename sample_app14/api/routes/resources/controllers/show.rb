# frozen_string_literal: true

module SampleApp14
  # Handles resources requests for the show action.
  class ResourcesShowController < MK::Controller
    route do |r|
      Booking.show(r)
    end
  end
end
