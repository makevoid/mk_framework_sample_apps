# frozen_string_literal: true

module SampleApp29
  class AllocationDraftsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :allocation_drafts)
    end
  end
end
