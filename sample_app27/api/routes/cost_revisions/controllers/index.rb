# frozen_string_literal: true

module SampleApp27
  class CostRevisionsIndexController < MK::Controller
    route do |r|
      CatalogReads.index(r, :cost_revisions)
    end
  end
end
