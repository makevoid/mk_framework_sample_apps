# frozen_string_literal: true

require_relative '../../../cart_operations'
module SampleApp8
  # Handles cart items requests for the update action.
  class CartItemsUpdateController < MK::Controller
    include CartOperations

    route do |r|
      write(r)
    end
  end
end
