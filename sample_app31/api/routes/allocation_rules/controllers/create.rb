# frozen_string_literal: true

module SampleApp31
  class AllocationRulesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :allocation_rules)
    end
  end
end
