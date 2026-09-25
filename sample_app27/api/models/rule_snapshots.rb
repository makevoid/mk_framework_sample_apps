# frozen_string_literal: true

module SampleApp27
  class RuleSnapshot < Sequel::Model(DB[:rule_snapshots])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:manifest]
    end
  end
end
