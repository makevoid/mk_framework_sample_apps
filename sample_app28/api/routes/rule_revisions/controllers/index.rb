# frozen_string_literal: true

module SampleApp28
  class RuleRevisionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :rule_revisions)
    end
  end
end
