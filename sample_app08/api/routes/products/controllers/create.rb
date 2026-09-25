# frozen_string_literal: true

module SampleApp8
  # Handles products requests for the create action.
  class ProductsCreateController < MK::Controller
    route do |r|
      attributes = r.input.permit(
        name: String, description: String, price_cents: Integer, image_url: String, category: String, stock: Integer
      )
      Product.new(attributes)
    end
  end
end
