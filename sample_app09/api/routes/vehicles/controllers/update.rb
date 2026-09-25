# frozen_string_literal: true

module SampleApp9
  # Handles vehicles requests for the update action.
  class VehiclesUpdateController < MK::Controller
    route do |r|
      record = Vehicle[r.path_params.fetch(:id)] or raise MK::NotFound
      attributes = r.input.permit(
        name: String, description: String, body_style: String, year: Integer, mileage_km: Integer, price_cents: Integer, battery_kwh: [Integer, Float],
        range_km: Integer, dc_charge_kw: Integer, ac_charge_kw: [Integer, Float], charge_minutes: Integer, battery_health: Integer, condition: String, image_url: String
      )
      record.set(attributes)
    end
  end
end
