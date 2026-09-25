# frozen_string_literal: true

module SampleApp30
  class HistoricalEventsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :historical_events)
    end
  end
end
