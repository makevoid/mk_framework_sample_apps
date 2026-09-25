# frozen_string_literal: true

module SampleApp32
  class SummarySnapshotsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :summary_snapshots)
    end
  end
end
