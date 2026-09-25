# frozen_string_literal: true

module SampleApp33
  class NeighborhoodsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :neighborhoods)
    end
  end
end
