# frozen_string_literal: true

module SampleApp28
  class HabitatCellsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :habitat_cells)
    end
  end
end
