# frozen_string_literal: true

module SampleApp8
  # Handles cart items requests for the delete action.
  class CartItemsDeleteController < MK::Controller
    route do |r|
      CartItem[r.path_params.fetch(:id)] or raise MK::NotFound
    end
  end
end
