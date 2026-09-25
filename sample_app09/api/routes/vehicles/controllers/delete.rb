# frozen_string_literal: true

module SampleApp9
  # Handles vehicles requests for the delete action.
  class VehiclesDeleteController < MK::Controller
    route do |r|
      vehicle = Vehicle[r.path_params.fetch(:id)] or raise MK::NotFound
      raise MK::Conflict, 'Reserved vehicles cannot be deleted' if Reservation.where(vehicle_id: vehicle.id).any?

      vehicle
    end
  end
end
