# frozen_string_literal: true

module SampleApp15
  # Handles pantry requests for the create action.
  class PantryCreateController < MK::Controller
    route do |r|
      Kitchen.stock(r)
    end
  end
end
