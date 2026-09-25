# frozen_string_literal: true

module SampleApp31
  class ReservoirsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :reservoirs)
    end
  end
end
