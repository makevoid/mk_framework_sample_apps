# frozen_string_literal: true

module SampleApp30
  class HistoricalEventsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :historical_events)
    end
  end
end
