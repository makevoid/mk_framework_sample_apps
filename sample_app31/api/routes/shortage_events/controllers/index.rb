# frozen_string_literal: true

module SampleApp31
  class ShortageEventsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :shortage_events)
    end
  end
end
