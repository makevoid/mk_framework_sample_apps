# frozen_string_literal: true

module SampleApp16
  # Handles workshops requests for the update action.
  class WorkshopsUpdateController < MK::Controller
    route do |r|
      Assembly.write_workshop(r)
    end
  end
end
