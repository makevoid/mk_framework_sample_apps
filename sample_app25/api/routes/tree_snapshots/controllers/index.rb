# frozen_string_literal: true

module SampleApp25
  class TreeSnapshotsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :tree_snapshots)
    end
  end
end
