# frozen_string_literal: true

module SampleApp25
  class MergeEvent < Sequel::Model(DB[:merge_events])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:reviewer, :notes, :before_state, :dependencies]
    end
  end
end
