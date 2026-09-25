# frozen_string_literal: true

module SampleApp28
  class FeedingRulesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :feeding_rules)
    end
  end
end
