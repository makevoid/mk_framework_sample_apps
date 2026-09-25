# frozen_string_literal: true

module SampleApp13
  # Handles catalog requests for the index action.
  class CatalogIndexController < MK::Controller
    route do |r|
      { categories: Directory::CATEGORIES, amenities: Directory::AMENITIES, total: Place.where(visible: true).count }
    end
  end
end
