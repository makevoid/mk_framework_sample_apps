# frozen_string_literal: true

module SampleApp16
  # Handles manage events requests for the update action.
  class ManageEventsUpdateController < MK::Controller
    route do |r|
      Assembly.write_event(r)
    end
  end
end
