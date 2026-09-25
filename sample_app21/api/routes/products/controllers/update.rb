# frozen_string_literal: true

module SampleApp21
  class ProductsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, Product, :products)
    end
  end
end
