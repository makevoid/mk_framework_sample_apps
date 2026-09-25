# frozen_string_literal: true

module SampleApp30
  class RoadSegmentsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :road_segments)
    end
  end
end
