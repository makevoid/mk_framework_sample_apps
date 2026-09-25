# frozen_string_literal: true

module SampleApp31
  class WaterNodesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :water_nodes)
    end
  end
end
