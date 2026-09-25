# frozen_string_literal: true

module SampleApp21
  class ProductionRunsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, ProductionRun, :production_runs)
    end
  end
end
