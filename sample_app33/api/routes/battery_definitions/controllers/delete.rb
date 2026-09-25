# frozen_string_literal: true

module SampleApp33
  class BatteryDefinitionsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :battery_definitions)
    end
  end
end
