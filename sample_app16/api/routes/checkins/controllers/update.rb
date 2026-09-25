# frozen_string_literal: true

module SampleApp16
  # Handles checkins requests for the update action.
  class CheckinsUpdateController < MK::Controller
    route do |r|
      Assembly.checkin(r)
    end
  end
end
