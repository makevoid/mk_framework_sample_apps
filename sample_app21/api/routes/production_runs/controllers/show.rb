# frozen_string_literal: true

module SampleApp21
  class ProductionRunsShowController < MK::Controller
    route do |r|
      Catalog.show(r, ProductionRun, :production_runs)
    end
  end
end
