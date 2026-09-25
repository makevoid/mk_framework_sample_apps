# frozen_string_literal: true

module SampleApp33
  class BatteryDefinition < Sequel::Model(DB[:battery_definitions])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:revision_id, :name, :capacity, :initial_units, :charge_limit, :discharge_limit, :charge_efficiency, :discharge_efficiency]
    end
  end
end
