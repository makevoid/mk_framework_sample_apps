# frozen_string_literal: true

module SampleApp12
  # Handles listings requests for the index action.
  class ListingsIndexController < MK::Controller
    route do |r|
      Market.list(r)
    end
  end
end
