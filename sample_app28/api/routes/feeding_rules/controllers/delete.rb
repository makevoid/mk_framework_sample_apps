# frozen_string_literal: true

module SampleApp28
  class FeedingRulesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :feeding_rules)
    end
  end
end
