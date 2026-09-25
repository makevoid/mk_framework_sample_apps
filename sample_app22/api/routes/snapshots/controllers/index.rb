# frozen_string_literal: true

module SampleApp22
  class SnapshotsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :snapshots)
    end
  end
end
