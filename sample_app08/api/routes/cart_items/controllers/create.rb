# frozen_string_literal: true

require_relative '../../../cart_operations'
module SampleApp8
  # Handles cart items requests for the create action.
  class CartItemsCreateController < MK::Controller
    include CartOperations

    route do |r|
      write(r, create: true)
    end
  end
end
