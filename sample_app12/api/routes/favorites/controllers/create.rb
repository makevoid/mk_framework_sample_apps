# frozen_string_literal: true

module SampleApp12
  # Handles favorites requests for the create action.
  class FavoritesCreateController < MK::Controller
    route do |r|
      Market.favorite(r)
    end
  end
end
