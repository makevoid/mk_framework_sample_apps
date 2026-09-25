# frozen_string_literal: true

module SampleApp21
  class QualityCheck < Sequel::Model(DB[:quality_checks])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:work_order_id, :result]
    end

    def self.public_attributes_list
      [:id, :work_order_id, :result, :notes, :version, :created_at, :updated_at]
    end
  end
end
