# frozen_string_literal: true

module SampleApp27
  class RuleSnapshotsIndexController < MK::Controller
    route do |r|
      CatalogReads.index(r, :rule_snapshots)
    end
  end
end
