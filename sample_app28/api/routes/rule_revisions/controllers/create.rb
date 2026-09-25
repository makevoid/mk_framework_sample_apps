# frozen_string_literal: true

module SampleApp28
  class RuleRevisionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :rule_revisions)
    end
  end
end
