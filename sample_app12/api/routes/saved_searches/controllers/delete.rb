# frozen_string_literal: true

module SampleApp12
  # Handles saved searches requests for the delete action.
  class SavedSearchesDeleteController < MK::Controller
    route do |r|
      Market.searches(r, :delete)
    end
  end
end
