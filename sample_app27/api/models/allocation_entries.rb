# frozen_string_literal: true

module SampleApp27
  class AllocationEntry < Sequel::Model(DB[:allocation_entries])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:reason]
    end
  end
end
