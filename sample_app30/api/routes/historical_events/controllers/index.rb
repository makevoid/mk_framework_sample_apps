# frozen_string_literal: true

module SampleApp30
  class HistoricalEventsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :historical_events)
    end
  end
end
