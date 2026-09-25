# frozen_string_literal: true

module SampleApp12
  # Formats create responses for favorites.
  class FavoritesCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      model
    end
  end
end
