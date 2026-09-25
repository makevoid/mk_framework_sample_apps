# frozen_string_literal: true

module SampleApp8
  # Handles products requests for the update action.
  class ProductsUpdateController < MK::Controller
    route do |r|
      record = Product[r.path_params.fetch(:id)] or raise MK::NotFound
      attributes = r.input.permit(
        name: String, description: String, price_cents: Integer, image_url: String, category: String, stock: Integer
      )
      record.set(attributes)
    end
  end
end
