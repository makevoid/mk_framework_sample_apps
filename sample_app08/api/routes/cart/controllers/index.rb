# frozen_string_literal: true

module SampleApp8
  # Handles cart requests for the index action.
  class CartIndexController < MK::Controller
    route do |r|
      items = DB[:cart_items].order(:id).all.map do |item|
        product = Product[item[:product_id]]
        item.merge(product: product.values, line_total_cents: product.price_cents * item[:quantity])
      end
      { items: items, quantity: items.sum { |item| item[:quantity] }, total_cents: items.sum { |item| item[:line_total_cents] } }
    end
  end
end
