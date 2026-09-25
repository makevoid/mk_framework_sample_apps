# frozen_string_literal: true

module SampleApp21
  class ProductsShowController < MK::Controller
    route do |r|
      Catalog.show(r, Product, :products)
    end
  end
end
