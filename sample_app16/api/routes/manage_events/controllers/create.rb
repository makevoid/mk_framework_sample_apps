# frozen_string_literal: true

module SampleApp16
  # Handles manage events requests for the create action.
  class ManageEventsCreateController < MK::Controller
    route do |r|
      Assembly.write_event(r, create: true)
    end
  end
end
