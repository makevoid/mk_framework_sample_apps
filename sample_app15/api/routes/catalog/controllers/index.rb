# frozen_string_literal: true

module SampleApp15
  # Handles catalog requests for the index action.
  class CatalogIndexController < MK::Controller
    route do |r|
      Kitchen.catalog(r)
    end
  end
end
