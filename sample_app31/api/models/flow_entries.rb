# frozen_string_literal: true

module SampleApp31
  class FlowEntry < Sequel::Model(DB[:flow_entries])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:turn_id, :channel_id, :sent, :received, :lost]
    end
  end
end
