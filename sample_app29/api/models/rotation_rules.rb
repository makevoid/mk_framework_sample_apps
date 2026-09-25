# frozen_string_literal: true

module SampleApp29
  class RotationRule < Sequel::Model(DB[:rotation_rules])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:severity, :reason]
    end
  end
end
