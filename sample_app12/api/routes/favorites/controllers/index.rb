# frozen_string_literal: true

module SampleApp12
  # Handles favorites requests for the index action.
  class FavoritesIndexController < MK::Controller
    route do |r|
      Market.list(r, :favorites)
    end
  end
end
