# frozen_string_literal: true

module SampleApp33
  class BatterySchedule < Sequel::Model(DB[:battery_schedules])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:revision_id, :interval, :mode, :units]
    end
  end
end
