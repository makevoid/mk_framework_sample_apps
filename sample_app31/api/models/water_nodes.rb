# frozen_string_literal: true

module SampleApp31
  class WaterNode < Sequel::Model(DB[:water_nodes])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:revision_id, :key, :name, :kind, :x, :y]
    end
  end
end
