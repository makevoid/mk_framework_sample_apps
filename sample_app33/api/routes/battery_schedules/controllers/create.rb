# frozen_string_literal: true

module SampleApp33
  class BatterySchedulesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :battery_schedules)
    end
  end
end
