# frozen_string_literal: true

module SampleApp16
  # Handles manage events requests for the show action.
  class ManageEventsShowController < MK::Controller
    route do |r|
      Assembly.manage_show(r)
    end
  end
end
