# frozen_string_literal: true

module SampleApp31
  class TurnInput < Sequel::Model(DB[:turn_inputs])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:run_id, :number, :inputs, :opening, :inflow, :delivered, :lost, :spilled, :closing, :shortage, :ledger]
    end
  end
end
