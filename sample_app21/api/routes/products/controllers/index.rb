# frozen_string_literal: true

module SampleApp21
  class ProductsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, Product, :products)
    end
  end
end
