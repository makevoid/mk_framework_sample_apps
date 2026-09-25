# frozen_string_literal: true

module SampleApp33
  class ScenarioRevisionsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :scenario_revisions)
    end
  end
end
