# frozen_string_literal: true

module SampleApp33
  class BatteryDefinitionsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :battery_definitions)
    end
  end
end
