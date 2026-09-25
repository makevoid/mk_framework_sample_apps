# frozen_string_literal: true

module SampleApp21
  class ProductsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, Product, :products)
    end
  end
end
