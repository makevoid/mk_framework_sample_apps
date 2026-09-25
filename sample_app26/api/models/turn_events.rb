# frozen_string_literal: true

module SampleApp26
  class TurnEvent < Sequel::Model(DB[:turn_events])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:action, :notes]
    end
  end
end
