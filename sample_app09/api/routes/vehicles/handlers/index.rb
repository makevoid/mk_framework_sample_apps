# frozen_string_literal: true

module SampleApp9
  # Formats index responses for vehicles.
  class VehiclesIndexHandler < MK::Handler
    handler do |r|
      { vehicles: model.map { |record| record.slice(*Vehicle.public_attributes_list) } }
    end
  end
end
