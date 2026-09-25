# frozen_string_literal: true

module SampleApp27
  class EligibilityDecision < Sequel::Model(DB[:eligibility_decisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:decision, :reason]
    end
  end
end
