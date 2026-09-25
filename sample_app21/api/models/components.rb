# frozen_string_literal: true

module SampleApp21
  class Component < Sequel::Model(DB[:components])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:product_id, :material_id]
      errors.add(:quantity, 'must be between 1 and 1000000') unless quantity.is_a?(Integer) && (1..1_000_000).cover?(quantity)
    end

    def self.public_attributes_list
      [:id, :product_id, :material_id, :quantity, :version, :created_at, :updated_at]
    end
  end
end
