# frozen_string_literal: true

module SampleApp26
  class RulesetRevisionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :ruleset_revisions)
    end
  end
end
