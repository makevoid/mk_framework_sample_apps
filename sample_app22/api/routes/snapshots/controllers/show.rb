# frozen_string_literal: true

module SampleApp22
  class SnapshotsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :snapshots)
    end
  end
end
