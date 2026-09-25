# frozen_string_literal: true

module SampleApp29
  class WaterReservationsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :water_reservations)
    end
  end
end
