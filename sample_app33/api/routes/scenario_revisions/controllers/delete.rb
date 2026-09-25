# frozen_string_literal: true

module SampleApp33
  class ScenarioRevisionsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :scenario_revisions)
    end
  end
end
