# frozen_string_literal: true

module SampleApp33
  class BatteryDefinitionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :battery_definitions)
    end
  end
end
