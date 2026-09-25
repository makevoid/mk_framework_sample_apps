# frozen_string_literal: true

module SampleApp27
  class EligibilityDecisionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :eligibility_decisions)
    end
  end
end
