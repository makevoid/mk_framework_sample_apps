# frozen_string_literal: true

module SampleApp29
  class BedCellsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :bed_cells)
    end
  end
end
