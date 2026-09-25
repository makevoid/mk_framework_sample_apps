# frozen_string_literal: true

module SampleApp8
  # Formats create responses for products.
  class ProductsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      { product: model.slice(*Product.public_attributes_list) }
    end
  end
end
