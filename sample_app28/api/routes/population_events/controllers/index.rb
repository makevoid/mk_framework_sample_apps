# frozen_string_literal: true

module SampleApp28
  class PopulationEventsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :population_events)
    end
  end
end
