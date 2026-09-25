# frozen_string_literal: true

module SampleApp25
  class EventsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :events)
    end
  end
end
