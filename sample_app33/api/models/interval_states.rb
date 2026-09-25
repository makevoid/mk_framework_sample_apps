# frozen_string_literal: true

module SampleApp33
  class IntervalState < Sequel::Model(DB[:interval_states])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:run_id, :number, :opening, :generation, :delivered, :closing, :mode, :explanation]
    end
  end
end
