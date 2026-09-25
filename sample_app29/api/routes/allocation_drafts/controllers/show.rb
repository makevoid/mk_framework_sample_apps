# frozen_string_literal: true

module SampleApp29
  class AllocationDraftsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :allocation_drafts)
    end
  end
end
