# frozen_string_literal: true

module SampleApp8
  # Formats update responses for products.
  class ProductsUpdateHandler < MK::Handler
    handler do |r|
      { product: model.slice(*Product.public_attributes_list) }
    end
  end
end
