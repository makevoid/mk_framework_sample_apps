# frozen_string_literal: true

module SampleApp24
  class ArchiveSnapshotsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :archive_snapshots)
    end
  end
end
