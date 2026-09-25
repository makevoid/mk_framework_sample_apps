# frozen_string_literal: true

module SampleApp31
  class ShortageEvent < Sequel::Model(DB[:shortage_events])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:turn_id, :node_key, :demand, :delivered, :unmet]
    end
  end
end
