# frozen_string_literal: true

module SampleApp25
  class EventsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :events)
    end
  end
end
