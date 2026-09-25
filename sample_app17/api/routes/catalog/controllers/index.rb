# frozen_string_literal: true

module SampleApp17
  # Handles catalog requests for the index action.
  class CatalogIndexController < MK::Controller
    route do |r|
      { currencies: Ledger::CURRENCIES, categories: Ledger::CATEGORIES }
    end
  end
end
