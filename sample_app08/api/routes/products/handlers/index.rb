# frozen_string_literal: true

module SampleApp8
  # Formats index responses for products.
  class ProductsIndexHandler < MK::Handler
    handler do |r|
      { products: model.map { |record| record.slice(*Product.public_attributes_list) } }
    end
  end
end
