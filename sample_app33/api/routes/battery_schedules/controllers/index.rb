# frozen_string_literal: true

module SampleApp33
  class BatterySchedulesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :battery_schedules)
    end
  end
end
