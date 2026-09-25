# frozen_string_literal: true

module SampleApp25
  class EventsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :events)
    end
  end
end
