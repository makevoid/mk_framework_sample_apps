# frozen_string_literal: true

module SampleApp31
  class SimulationRunsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :simulation_runs)
    end
  end
end
