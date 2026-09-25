# frozen_string_literal: true

module SampleApp12
  # Handles catalog requests for the index action.
  class CatalogIndexController < MK::Controller
    route do |r|
      { categories: Market::CATEGORIES, towns: Market::TOWNS, conditions: Market::CONDITIONS, brands: Market.public_scope.distinct.order(:brand).select_map(:brand),
        total: Market.public_scope.count }
    end
  end
end
