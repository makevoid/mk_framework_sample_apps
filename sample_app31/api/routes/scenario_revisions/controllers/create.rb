# frozen_string_literal: true

module SampleApp31
  class ScenarioRevisionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :scenario_revisions)
    end
  end
end
