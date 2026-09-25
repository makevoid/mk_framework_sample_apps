# frozen_string_literal: true

module SampleApp27
  class EligibilityDecisionsShowController < MK::Controller
    route do |r|
      CatalogReads.show(r, :eligibility_decisions)
    end
  end
end
