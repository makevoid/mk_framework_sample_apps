# frozen_string_literal: true

module SampleApp31
  class WaterNodesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :water_nodes)
    end
  end
end
