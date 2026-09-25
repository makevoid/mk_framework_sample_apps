# frozen_string_literal: true

module SampleApp8
  # Formats delete responses for products.
  class ProductsDeleteHandler < MK::Handler
    handler do |r|
      { product: model.slice(*Product.public_attributes_list) }
    end
  end
end
