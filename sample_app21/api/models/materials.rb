# frozen_string_literal: true

module SampleApp21
  class Material < Sequel::Model(DB[:materials])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name, :sku, :unit]
      errors.add(:reorder_point, 'must be between 0 and 1000000') unless reorder_point.is_a?(Integer) && (0..1_000_000).cover?(reorder_point)
    end

    def self.public_attributes_list
      [:id, :name, :sku, :unit, :reorder_point, :version, :created_at, :updated_at]
    end
  end
end
