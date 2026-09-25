# frozen_string_literal: true

module SampleApp8
  # Formats create responses for cart items.
  class CartItemsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      { cart_item: model }
    end
  end
end
