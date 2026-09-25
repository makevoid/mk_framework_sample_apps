# frozen_string_literal: true

module SampleApp31
  class ReservoirsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :reservoirs)
    end
  end
end
