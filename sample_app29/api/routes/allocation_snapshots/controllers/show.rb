# frozen_string_literal: true

module SampleApp29
  class AllocationSnapshotsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :allocation_snapshots)
    end
  end
end
