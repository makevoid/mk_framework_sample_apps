# frozen_string_literal: true

module SampleApp30
  class EraSnapshotsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :era_snapshots)
    end
  end
end
