# frozen_string_literal: true

module SampleApp30
  class RoadSegmentsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :road_segments)
    end
  end
end
