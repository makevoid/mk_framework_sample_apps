# frozen_string_literal: true

module SampleApp31
  class ShortageEventsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :shortage_events)
    end
  end
end
