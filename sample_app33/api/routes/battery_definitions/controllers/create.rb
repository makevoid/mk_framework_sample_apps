# frozen_string_literal: true

module SampleApp33
  class BatteryDefinitionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :battery_definitions)
    end
  end
end
