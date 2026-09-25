# frozen_string_literal: true

module SampleApp21
  class ReservationsShowController < MK::Controller
    route do |r|
      Catalog.show(r, Reservation, :reservations)
    end
  end
end
