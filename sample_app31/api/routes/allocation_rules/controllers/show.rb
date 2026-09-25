# frozen_string_literal: true

module SampleApp31
  class AllocationRulesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :allocation_rules)
    end
  end
end
