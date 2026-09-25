# frozen_string_literal: true

module SampleApp16
  # Handles workshops requests for the delete action.
  class WorkshopsDeleteController < MK::Controller
    route do |r|
      Assembly.delete_workshop(r)
    end
  end
end
