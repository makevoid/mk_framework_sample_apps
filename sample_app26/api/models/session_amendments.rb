# frozen_string_literal: true

module SampleApp26
  class SessionAmendment < Sequel::Model(DB[:session_amendments])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:kind, :value, :reason, :author]
    end
  end
end
