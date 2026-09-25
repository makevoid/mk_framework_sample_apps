# frozen_string_literal: true

module SampleApp33
  class SimulationRunsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :simulation_runs)
    end
  end
end
