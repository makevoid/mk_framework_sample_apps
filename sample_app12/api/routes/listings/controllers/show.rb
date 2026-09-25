# frozen_string_literal: true

module SampleApp12
  # Handles listings requests for the show action.
  class ListingsShowController < MK::Controller
    route do |r|
      Market.show(r)
    end
  end
end
