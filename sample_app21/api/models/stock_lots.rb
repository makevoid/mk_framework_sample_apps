# frozen_string_literal: true

module SampleApp21
  class StockLot < Sequel::Model(DB[:stock_lots])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name, :material_id, :supplier_id]
      errors.add(:quantity, 'must be between 1 and 1000000') unless quantity.is_a?(Integer) && (1..1_000_000).cover?(quantity)
      errors.add(:reserved, 'must be between 0 and 1000000') unless reserved.is_a?(Integer) && (0..1_000_000).cover?(reserved)
    end

    def self.public_attributes_list
      [:id, :name, :material_id, :supplier_id, :quantity, :reserved, :version, :created_at, :updated_at]
    end
  end
end
