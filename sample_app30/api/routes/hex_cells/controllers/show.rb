# frozen_string_literal: true

module SampleApp30
  class HexCellsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :hex_cells)
    end
  end
end
