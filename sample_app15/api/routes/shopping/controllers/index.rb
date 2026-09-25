# frozen_string_literal: true

module SampleApp15
  # Handles shopping requests for the index action.
  class ShoppingIndexController < MK::Controller
    route do |r|
      Kitchen.shopping(r)
    end
  end
end
