# frozen_string_literal: true

module SampleApp9
  # Formats update responses for vehicles.
  class VehiclesUpdateHandler < MK::Handler
    handler do |r|
      { vehicle: model.slice(*Vehicle.public_attributes_list) }
    end
  end
end
