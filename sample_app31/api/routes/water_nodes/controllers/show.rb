# frozen_string_literal: true

module SampleApp31
  class WaterNodesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :water_nodes)
    end
  end
end
