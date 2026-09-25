# frozen_string_literal: true

module SampleApp16
  # Handles workshops requests for the create action.
  class WorkshopsCreateController < MK::Controller
    route do |r|
      Assembly.write_workshop(r, create: true)
    end
  end
end
