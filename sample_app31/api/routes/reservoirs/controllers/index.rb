# frozen_string_literal: true

module SampleApp31
  class ReservoirsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :reservoirs)
    end
  end
end
