# frozen_string_literal: true

module SampleApp30
  class HistoricalEventsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :historical_events)
    end
  end
end
