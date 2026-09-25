# frozen_string_literal: true

module SampleApp27
  class RuleSnapshotsShowController < MK::Controller
    route do |r|
      CatalogReads.show(r, :rule_snapshots)
    end
  end
end
