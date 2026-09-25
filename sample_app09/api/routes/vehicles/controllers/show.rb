# frozen_string_literal: true

module SampleApp9
  # Handles vehicles requests for the show action.
  class VehiclesShowController < MK::Controller
    route do |r|
      Vehicle[r.path_params.fetch(:id)] or raise MK::NotFound
    end
  end
end
