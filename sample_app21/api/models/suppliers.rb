# frozen_string_literal: true

module SampleApp21
  class Supplier < Sequel::Model(DB[:suppliers])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name]
      errors.add(:lead_days, 'must be between 0 and 1000000') unless lead_days.is_a?(Integer) && (0..1_000_000).cover?(lead_days)
    end

    def self.public_attributes_list
      [:id, :name, :contact, :lead_days, :version, :created_at, :updated_at]
    end
  end
end
