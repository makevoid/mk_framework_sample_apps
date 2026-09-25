# frozen_string_literal: true

module SampleApp27
  class ResultSnapshotsShowController < MK::Controller
    route do |r|
      CatalogReads.show(r, :result_snapshots)
    end
  end
end
