# frozen_string_literal: true

module SampleApp30
  class RiverSegmentsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :river_segments)
    end
  end
end
