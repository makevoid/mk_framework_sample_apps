# frozen_string_literal: true

module SampleApp29
  class BedCellsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :bed_cells)
    end
  end
end
