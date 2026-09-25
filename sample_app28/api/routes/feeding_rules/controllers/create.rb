# frozen_string_literal: true

module SampleApp28
  class FeedingRulesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :feeding_rules)
    end
  end
end
