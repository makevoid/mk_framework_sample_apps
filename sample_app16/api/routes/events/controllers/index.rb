# frozen_string_literal: true

module SampleApp16
  # Handles events requests for the index action.
  class EventsIndexController < MK::Controller
    route do |r|
      Assembly.events(r)
    end
  end
end
