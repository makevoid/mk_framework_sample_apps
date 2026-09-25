# frozen_string_literal: true

module SampleApp16
  # Handles catalog requests for the index action.
  class CatalogIndexController < MK::Controller
    route do |r|
      { tags: Assembly::TAGS }
    end
  end
end
