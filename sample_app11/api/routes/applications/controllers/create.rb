# frozen_string_literal: true

module SampleApp11
  # Handles applications requests for the create action.
  class ApplicationsCreateController < MK::Controller
    route do |r|
      Board.apply(r)
    end
  end
end
