# frozen_string_literal: true

module SampleApp16
  # Handles attendees requests for the index action.
  class AttendeesIndexController < MK::Controller
    route do |r|
      Assembly.attendees(r)
    end
  end
end
