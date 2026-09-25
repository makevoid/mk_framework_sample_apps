# frozen_string_literal: true

module SampleApp8
  # Keeps cart merging and stock checks in one immediate transaction.
  module CartOperations
    include MK::Persistence
    def write(request, create: false)
      values = request.input.permit(product_id: Integer, quantity: Integer)
      quantity = values.fetch(:quantity) { raise MK::BadRequest, 'Quantity is required' }
      raise MK::ValidationError.new(details: { quantity: ['must be between 1 and 999'] }) unless (1..999).cover?(quantity)

      DB.transaction(mode: :immediate) do
        product, record = cart_target(request, values, create)
        quantity += record.quantity if create
        raise MK::Conflict, 'Requested quantity exceeds available stock' if quantity > product.stock

        record.quantity = quantity
        persist(record).values
      end
    end

    def cart_target(request, values, create)
      if create
        product = Product[values[:product_id]] or raise MK::NotFound, 'Product not found'
        record = CartItem.first(product_id: product.id) || CartItem.new(product_id: product.id, quantity: 0)
      else
        record = CartItem[request.path_params.fetch(:id)] or raise MK::NotFound
        product = Product[record.product_id]
      end
      [product, record]
    end
  end
end
