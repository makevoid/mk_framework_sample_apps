# frozen_string_literal: true

module SampleApp31
  class ScenarioRevisionsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :scenario_revisions)
    end
  end
end
