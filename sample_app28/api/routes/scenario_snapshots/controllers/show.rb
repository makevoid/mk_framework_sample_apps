# frozen_string_literal: true

module SampleApp28
  class ScenarioSnapshotsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :scenario_snapshots)
    end
  end
end
