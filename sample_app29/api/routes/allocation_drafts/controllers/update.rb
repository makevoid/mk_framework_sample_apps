# frozen_string_literal: true

module SampleApp29
  class AllocationDraftsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :allocation_drafts)
    end
  end
end
