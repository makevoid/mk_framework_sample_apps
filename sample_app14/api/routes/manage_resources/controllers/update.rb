# frozen_string_literal: true

module SampleApp14
  # Handles manage resources requests for the update action.
  class ManageResourcesUpdateController < MK::Controller
    route do |r|
      Booking.resource_write(r)
    end
  end
end
