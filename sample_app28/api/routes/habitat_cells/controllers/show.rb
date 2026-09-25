# frozen_string_literal: true

module SampleApp28
  class HabitatCellsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :habitat_cells)
    end
  end
end
