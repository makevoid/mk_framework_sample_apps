# frozen_string_literal: true

module SampleApp15
  # Handles pantry requests for the index action.
  class PantryIndexController < MK::Controller
    route do |r|
      Kitchen.pantry(r)
    end
  end
end
