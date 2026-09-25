# frozen_string_literal: true

module SampleApp30
  class HistoricalEventsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :historical_events)
    end
  end
end
