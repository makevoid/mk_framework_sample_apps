# frozen_string_literal: true

module SampleApp30
  class RiverSegmentsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :river_segments)
    end
  end
end
