# frozen_string_literal: true

module SampleApp30
  class RiverSegmentsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :river_segments)
    end
  end
end
