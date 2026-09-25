# frozen_string_literal: true

module SampleApp33
  class NeighborhoodsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :neighborhoods)
    end
  end
end
