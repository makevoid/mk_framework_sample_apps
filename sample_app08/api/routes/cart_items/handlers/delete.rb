# frozen_string_literal: true

module SampleApp8
  # Formats delete responses for cart items.
  class CartItemsDeleteHandler < MK::Handler
    handler do |r|
      r.response.status = 200
      { cart_item: model }
    end
  end
end
