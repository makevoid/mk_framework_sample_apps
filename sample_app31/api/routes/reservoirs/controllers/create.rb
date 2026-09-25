# frozen_string_literal: true

module SampleApp31
  class ReservoirsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :reservoirs)
    end
  end
end
