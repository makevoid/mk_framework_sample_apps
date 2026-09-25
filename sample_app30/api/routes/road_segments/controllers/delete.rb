# frozen_string_literal: true

module SampleApp30
  class RoadSegmentsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :road_segments)
    end
  end
end
