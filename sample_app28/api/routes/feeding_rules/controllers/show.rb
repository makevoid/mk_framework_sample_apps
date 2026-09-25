# frozen_string_literal: true

module SampleApp28
  class FeedingRulesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :feeding_rules)
    end
  end
end
