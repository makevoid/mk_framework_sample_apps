# frozen_string_literal: true

module SampleApp14
  # Handles catalog requests for the index action.
  class CatalogIndexController < MK::Controller
    route do |r|
      Booking.catalog(r)
    end
  end
end
