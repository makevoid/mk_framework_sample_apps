# frozen_string_literal: true

module SampleApp16
  # Handles events requests for the show action.
  class EventsShowController < MK::Controller
    route do |r|
      Assembly.show(r)
    end
  end
end
