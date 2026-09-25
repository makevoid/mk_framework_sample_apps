# frozen_string_literal: true

module SampleApp30
  class RiverSegmentsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :river_segments)
    end
  end
end
