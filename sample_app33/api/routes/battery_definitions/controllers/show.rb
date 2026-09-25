# frozen_string_literal: true

module SampleApp33
  class BatteryDefinitionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :battery_definitions)
    end
  end
end
