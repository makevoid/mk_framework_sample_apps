# frozen_string_literal: true

module SampleApp28
  class RuleRevisionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :rule_revisions)
    end
  end
end
