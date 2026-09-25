# frozen_string_literal: true

module SampleApp28
  class Intervention < Sequel::Model(DB[:interventions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:kind, :reason]
    end
  end
end
