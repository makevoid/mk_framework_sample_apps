# frozen_string_literal: true

module SampleApp18
  # Handles catalog requests for the index action.
  class CatalogIndexController < MK::Controller
    route do |r|
      Domain.catalog_index(r)
    end
  end
end
