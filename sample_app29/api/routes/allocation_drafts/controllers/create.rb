# frozen_string_literal: true

module SampleApp29
  class AllocationDraftsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :allocation_drafts)
    end
  end
end
