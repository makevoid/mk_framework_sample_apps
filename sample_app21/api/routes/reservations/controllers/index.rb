# frozen_string_literal: true

module SampleApp21
  class ReservationsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, Reservation, :reservations)
    end
  end
end
