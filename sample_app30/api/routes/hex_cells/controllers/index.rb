# frozen_string_literal: true

module SampleApp30
  class HexCellsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :hex_cells)
    end
  end
end
