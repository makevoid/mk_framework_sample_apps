# frozen_string_literal: true

module SampleApp13
  # Handles places requests for the index action.
  class PlacesIndexController < MK::Controller
    route do |r|
      Directory.list(r)
    end
  end
end
