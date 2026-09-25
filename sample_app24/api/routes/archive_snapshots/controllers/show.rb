# frozen_string_literal: true

module SampleApp24
  class ArchiveSnapshotsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :archive_snapshots)
    end
  end
end
