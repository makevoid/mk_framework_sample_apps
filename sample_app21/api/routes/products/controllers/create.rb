# frozen_string_literal: true

module SampleApp21
  class ProductsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, Product, :products)
    end
  end
end
