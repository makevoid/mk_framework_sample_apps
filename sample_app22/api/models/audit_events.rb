# frozen_string_literal: true

module SampleApp22
  class AuditEvent < Sequel::Model(DB[:audit_events])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true

    def validate
      super
      validates_presence [:name]
    end
  end
end
