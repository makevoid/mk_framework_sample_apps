# frozen_string_literal: true

module SampleApp33
  class DispatchPolicy < Sequel::Model(DB[:dispatch_policies])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:revision_id, :minimum_reserve]
    end
  end
end
