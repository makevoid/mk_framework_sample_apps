# frozen_string_literal: true

module SampleApp30
  class RiverSegmentsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :river_segments)
    end
  end
end
