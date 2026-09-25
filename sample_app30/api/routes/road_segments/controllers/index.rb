# frozen_string_literal: true

module SampleApp30
  class RoadSegmentsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :road_segments)
    end
  end
end
