# frozen_string_literal: true

module SampleApp12
  # Handles favorites requests for the delete action.
  class FavoritesDeleteController < MK::Controller
    route do |r|
      Market.favorite(r, remove: true)
    end
  end
end
