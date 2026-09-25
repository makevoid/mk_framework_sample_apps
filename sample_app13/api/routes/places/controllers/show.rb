# frozen_string_literal: true

module SampleApp13
  # Handles places requests for the show action.
  class PlacesShowController < MK::Controller
    route do |r|
      Directory.show(r)
    end
  end
end
