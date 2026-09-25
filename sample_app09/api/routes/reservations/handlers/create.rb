# frozen_string_literal: true

module SampleApp9
  # Formats create responses for reservations.
  class ReservationsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      { reservation: model, message: 'Vehicle reserved. No payment taken.' }
    end
  end
end
