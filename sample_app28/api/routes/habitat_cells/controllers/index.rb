# frozen_string_literal: true

module SampleApp28
  class HabitatCellsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :habitat_cells)
    end
  end
end
