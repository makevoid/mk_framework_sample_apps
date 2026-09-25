# frozen_string_literal: true

module SampleApp9
  # Formats create responses for vehicles.
  class VehiclesCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      { vehicle: model.slice(*Vehicle.public_attributes_list) }
    end
  end
end
