# frozen_string_literal: true

module SampleApp12
  # Handles saved searches requests for the index action.
  class SavedSearchesIndexController < MK::Controller
    route do |r|
      Market.searches(r, :index)
    end
  end
end
