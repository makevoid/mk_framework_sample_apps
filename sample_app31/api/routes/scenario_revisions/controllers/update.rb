# frozen_string_literal: true

module SampleApp31
  class ScenarioRevisionsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :scenario_revisions)
    end
  end
end
