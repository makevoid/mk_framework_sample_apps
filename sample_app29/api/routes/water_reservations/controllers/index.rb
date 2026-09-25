# frozen_string_literal: true

module SampleApp29
  class WaterReservationsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :water_reservations)
    end
  end
end
