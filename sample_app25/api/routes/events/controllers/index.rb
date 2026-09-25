# frozen_string_literal: true

module SampleApp25
  class EventsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :events)
    end
  end
end
