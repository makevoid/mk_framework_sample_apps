# frozen_string_literal: true

module SampleApp27
  class AllocationEntriesIndexController < MK::Controller
    route do |r|
      CatalogReads.index(r, :allocation_entries)
    end
  end
end
