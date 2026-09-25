# frozen_string_literal: true

module SampleApp27
  class EligibilityDecisionsIndexController < MK::Controller
    route do |r|
      CatalogReads.index(r, :eligibility_decisions)
    end
  end
end
