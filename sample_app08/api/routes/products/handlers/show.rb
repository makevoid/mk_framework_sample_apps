# frozen_string_literal: true

module SampleApp8
  # Formats show responses for products.
  class ProductsShowHandler < MK::Handler
    handler do |r|
      { product: model.slice(*Product.public_attributes_list) }
    end
  end
end
