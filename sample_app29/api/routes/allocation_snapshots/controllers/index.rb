# frozen_string_literal: true

module SampleApp29
  class AllocationSnapshotsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :allocation_snapshots)
    end
  end
end
