# frozen_string_literal: true

module SampleApp12
  # Handles saved searches requests for the create action.
  class SavedSearchesCreateController < MK::Controller
    route do |r|
      Market.searches(r, :create)
    end
  end
end
