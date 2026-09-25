# frozen_string_literal: true

module SampleApp8
  # Handles products requests for the index action.
  class ProductsIndexController < MK::Controller
    route do |r|
      page = r.page
      scope = Product.order(:id)
      category = r.input.permit(category: String)[:category]
      scope = scope.where(category: category) if category && !category.empty?
      scope.limit(page[:limit], page[:offset])
    end
  end
end
