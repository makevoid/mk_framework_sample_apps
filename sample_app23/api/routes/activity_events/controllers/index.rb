# frozen_string_literal: true

module SampleApp23
  class ActivityEventsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :activity_events)
    end
  end
end
