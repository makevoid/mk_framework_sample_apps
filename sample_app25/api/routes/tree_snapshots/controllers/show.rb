# frozen_string_literal: true

module SampleApp25
  class TreeSnapshotsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :tree_snapshots)
    end
  end
end
