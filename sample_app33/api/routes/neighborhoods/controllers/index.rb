# frozen_string_literal: true

module SampleApp33
  class NeighborhoodsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :neighborhoods)
    end
  end
end
