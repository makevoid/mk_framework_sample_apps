# frozen_string_literal: true

module SampleApp26
  class TurnEventsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :turn_events)
    end
  end
end
