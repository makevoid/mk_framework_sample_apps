# frozen_string_literal: true

module SampleApp29
  class UsageEntry < Sequel::Model(DB[:usage_entries])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:kind, :notes]
    end
  end
end
