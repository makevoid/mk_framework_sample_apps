# frozen_string_literal: true

require 'securerandom'

module SampleApp9
  # Handles reservations requests for the create action.
  class ReservationsCreateController < MK::Controller
    include MK::Persistence
    route do |r|
      attributes = r.input.permit(vehicle_id: Integer, name: String, email: String, phone: String)
      [:name, :email, :phone].each { |key| attributes[key] = attributes[key].strip if attributes[key] }
      DB.transaction(mode: :immediate) do
        vehicle = Vehicle[attributes[:vehicle_id]] or raise MK::NotFound, 'Vehicle not found'
        raise MK::Conflict, 'This vehicle is already reserved' unless vehicle.availability == 'available'

        reservation = persist(Reservation.new(attributes.merge(reference: SecureRandom.hex(8).upcase)))
        persist(vehicle.set(availability: 'reserved'))
        reservation.values.slice(:reference, :vehicle_id, :created_at)
      end
    end
  end
end
