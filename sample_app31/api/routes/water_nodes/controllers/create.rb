# frozen_string_literal: true

module SampleApp31
  class WaterNodesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :water_nodes)
    end
  end
end
