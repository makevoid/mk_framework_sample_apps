# frozen_string_literal: true

module SampleApp31
  class WaterNodesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :water_nodes)
    end
  end
end
