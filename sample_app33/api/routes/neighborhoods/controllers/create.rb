# frozen_string_literal: true

module SampleApp33
  class NeighborhoodsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :neighborhoods)
    end
  end
end
