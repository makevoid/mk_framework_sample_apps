# frozen_string_literal: true

module SampleApp28
  class PopulationEventsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :population_events)
    end
  end
end
