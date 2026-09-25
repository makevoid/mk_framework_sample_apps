# frozen_string_literal: true

module SampleApp8
  # Handles products requests for the delete action.
  class ProductsDeleteController < MK::Controller
    route do |r|
      Product[r.path_params.fetch(:id)] or raise MK::NotFound
    end
  end
end
