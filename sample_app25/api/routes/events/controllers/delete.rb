# frozen_string_literal: true

module SampleApp25
  class EventsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :events)
    end
  end
end
