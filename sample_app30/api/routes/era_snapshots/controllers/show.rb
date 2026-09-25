# frozen_string_literal: true

module SampleApp30
  class EraSnapshotsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :era_snapshots)
    end
  end
end
