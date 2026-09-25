# frozen_string_literal: true

module SampleApp9
  # Formats show responses for vehicles.
  class VehiclesShowHandler < MK::Handler
    handler do |r|
      { vehicle: model.slice(*Vehicle.public_attributes_list) }
    end
  end
end
