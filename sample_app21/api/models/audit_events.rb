# frozen_string_literal: true

module SampleApp21
  class AuditEvent < Sequel::Model(DB[:audit_events])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name, :entity]
      errors.add(:entity_id, 'must be between 1 and 1000000') unless entity_id.is_a?(Integer) && (1..1_000_000).cover?(entity_id)
    end

    def self.public_attributes_list
      [:id, :name, :entity, :entity_id, :details, :version, :created_at, :updated_at]
    end
  end
end
