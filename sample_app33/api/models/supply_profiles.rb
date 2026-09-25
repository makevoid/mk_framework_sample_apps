# frozen_string_literal: true

module SampleApp33
  class SupplyProfile < Sequel::Model(DB[:supply_profiles])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:generator_id, :units]
    end
  end
end
