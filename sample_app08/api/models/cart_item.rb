# frozen_string_literal: true

module SampleApp8
  # Sequel model and validation rules for cart item records.
  class CartItem < Sequel::Model(DB[:cart_items])
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:product_id, :quantity]
      errors.add(:quantity, 'must be between 1 and 999') unless quantity.is_a?(Integer) && (1..999).cover?(quantity)
    end
  end
end
