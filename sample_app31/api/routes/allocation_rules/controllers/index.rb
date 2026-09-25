# frozen_string_literal: true

module SampleApp31
  class AllocationRulesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :allocation_rules)
    end
  end
end
