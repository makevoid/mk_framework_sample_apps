# frozen_string_literal: true

module SampleApp23
  class ActivityEventsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :activity_events)
    end
  end
end
