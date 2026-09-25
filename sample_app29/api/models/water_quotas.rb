# frozen_string_literal: true

module SampleApp29
  class WaterQuota < Sequel::Model(DB[:water_quotas])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence []
    end
  end
end
