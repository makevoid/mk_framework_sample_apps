# frozen_string_literal: true

module SampleApp31
  class AllocationRule < Sequel::Model(DB[:allocation_rules])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:channel_id, :priority]
    end
  end
end
