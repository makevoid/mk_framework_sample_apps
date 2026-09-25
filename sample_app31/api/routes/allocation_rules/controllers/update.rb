# frozen_string_literal: true

module SampleApp31
  class AllocationRulesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :allocation_rules)
    end
  end
end
