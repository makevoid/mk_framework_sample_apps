# frozen_string_literal: true

module SampleApp28
  class FeedingRulesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :feeding_rules)
    end
  end
end
