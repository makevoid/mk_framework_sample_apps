# frozen_string_literal: true

module SampleApp33
  class BatterySchedulesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :battery_schedules)
    end
  end
end
