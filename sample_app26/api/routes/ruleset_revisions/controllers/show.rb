# frozen_string_literal: true

module SampleApp26
  class RulesetRevisionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :ruleset_revisions)
    end
  end
end
