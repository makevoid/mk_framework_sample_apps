# frozen_string_literal: true

module SampleApp21
  class ProductionRun < Sequel::Model(DB[:production_runs])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:work_order_id, :operation_id]
      errors.add(:quantity, 'must be between 1 and 1000000') unless quantity.is_a?(Integer) && (1..1_000_000).cover?(quantity)
    end

    def self.public_attributes_list
      [:id, :work_order_id, :operation_id, :quantity, :notes, :version, :created_at, :updated_at]
    end
  end
end
