# frozen_string_literal: true

module SampleApp33
  class NeighborhoodsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :neighborhoods)
    end
  end
end
