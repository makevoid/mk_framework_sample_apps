# frozen_string_literal: true

module SampleApp32
  class SummarySnapshotsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :summary_snapshots)
    end
  end
end
