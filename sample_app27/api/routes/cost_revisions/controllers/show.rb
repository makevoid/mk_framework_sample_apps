# frozen_string_literal: true

module SampleApp27
  class CostRevisionsShowController < MK::Controller
    route do |r|
      CatalogReads.show(r, :cost_revisions)
    end
  end
end
