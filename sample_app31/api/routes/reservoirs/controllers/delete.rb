# frozen_string_literal: true

module SampleApp31
  class ReservoirsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :reservoirs)
    end
  end
end
