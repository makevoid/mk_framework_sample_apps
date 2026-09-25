# frozen_string_literal: true

module SampleApp14
  # Handles manage resources requests for the create action.
  class ManageResourcesCreateController < MK::Controller
    route do |r|
      Booking.resource_write(r, create: true)
    end
  end
end
