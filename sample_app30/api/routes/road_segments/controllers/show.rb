# frozen_string_literal: true

module SampleApp30
  class RoadSegmentsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :road_segments)
    end
  end
end
