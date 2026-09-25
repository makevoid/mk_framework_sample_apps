# frozen_string_literal: true

module SampleApp33
  class BatterySchedulesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :battery_schedules)
    end
  end
end
