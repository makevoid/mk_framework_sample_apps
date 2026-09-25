# frozen_string_literal: true

module SampleApp8
  # Formats update responses for cart items.
  class CartItemsUpdateHandler < MK::Handler
    handler do |r|
      r.response.status = 200
      { cart_item: model }
    end
  end
end
