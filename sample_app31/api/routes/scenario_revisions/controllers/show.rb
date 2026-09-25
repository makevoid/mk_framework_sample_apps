# frozen_string_literal: true

module SampleApp31
  class ScenarioRevisionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :scenario_revisions)
    end
  end
end
