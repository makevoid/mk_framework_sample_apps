# frozen_string_literal: true

module SampleApp15
  # Handles pantry requests for the delete action.
  class PantryDeleteController < MK::Controller
    route do |r|
      Kitchen.remove_stock(r)
    end
  end
end
