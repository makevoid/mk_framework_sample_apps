# frozen_string_literal: true

module SampleApp26
  class TurnEventsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :turn_events)
    end
  end
end
