# frozen_string_literal: true

module SampleApp29
  class AllocationDraftsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :allocation_drafts)
    end
  end
end
