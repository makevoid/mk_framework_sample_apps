# frozen_string_literal: true

module SampleApp13
  # Handles manage places requests for the update action.
  class ManagePlacesUpdateController < MK::Controller
    route do |r|
      Directory.visibility(r)
    end
  end
end
