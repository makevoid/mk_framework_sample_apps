# frozen_string_literal: true

module SampleApp26
  class RulesetRevisionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :ruleset_revisions)
    end
  end
end
