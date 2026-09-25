# frozen_string_literal: true

module SampleApp27
  class CostRevisionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :cost_revisions)
    end
  end
end
