# frozen_string_literal: true

module SampleApp27
  class AllocationEntriesShowController < MK::Controller
    route do |r|
      CatalogReads.show(r, :allocation_entries)
    end
  end
end
