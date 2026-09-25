# frozen_string_literal: true

module SampleApp29
  class WaterReservation < Sequel::Model(DB[:water_reservations])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:notes]
    end
  end
end
