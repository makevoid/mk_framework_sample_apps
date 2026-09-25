# frozen_string_literal: true

module SampleApp33
  class BatterySchedulesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :battery_schedules)
    end
  end
end
