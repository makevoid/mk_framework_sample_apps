# frozen_string_literal: true

module SampleApp9
  # Formats delete responses for vehicles.
  class VehiclesDeleteHandler < MK::Handler
    handler do |r|
      { vehicle: model.slice(*Vehicle.public_attributes_list) }
    end
  end
end
