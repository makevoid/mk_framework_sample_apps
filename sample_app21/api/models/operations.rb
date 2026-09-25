# frozen_string_literal: true

module SampleApp21
  class Operation < Sequel::Model(DB[:operations])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:work_order_id, :workstation_id, :name, :status]
      errors.add(:position, 'must be between 1 and 1000000') unless position.is_a?(Integer) && (1..1_000_000).cover?(position)
    end

    def self.public_attributes_list
      [:id, :work_order_id, :workstation_id, :name, :position, :status, :version, :created_at, :updated_at]
    end
  end
end
