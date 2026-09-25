# frozen_string_literal: true

module SampleApp33
  class ScenarioRevisionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :scenario_revisions)
    end
  end
end
