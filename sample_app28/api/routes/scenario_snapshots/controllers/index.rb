# frozen_string_literal: true

module SampleApp28
  class ScenarioSnapshotsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :scenario_snapshots)
    end
  end
end
