# frozen_string_literal: true

module SampleApp31
  class AllocationRulesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :allocation_rules)
    end
  end
end
