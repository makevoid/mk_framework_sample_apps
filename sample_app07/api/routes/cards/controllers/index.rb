# frozen_string_literal: true

require 'date'
require_relative '../../../card_support/filters'

module SampleApp7
  # Handles cards requests for the index action.
  class CardsIndexController < MK::Controller
    include CardFilters

    route do |r|
      page = r.page
      filtered_dataset(r).limit(page[:limit], page[:offset]).all
    end
  end
end
