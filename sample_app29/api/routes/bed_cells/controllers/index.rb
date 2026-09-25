# frozen_string_literal: true

module SampleApp29
  class BedCellsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :bed_cells)
    end
  end
end
