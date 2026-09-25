# frozen_string_literal: true

module SampleApp16
  # Handles manage events requests for the index action.
  class ManageEventsIndexController < MK::Controller
    route do |r|
      Assembly.managed(r)
    end
  end
end
