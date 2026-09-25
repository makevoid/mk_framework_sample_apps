# frozen_string_literal: true

module SampleApp27
  class ResultSnapshotsIndexController < MK::Controller
    route do |r|
      CatalogReads.index(r, :result_snapshots)
    end
  end
end
