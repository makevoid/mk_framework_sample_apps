# frozen_string_literal: true

module SampleApp33
  class EnergyLedgerEntry < Sequel::Model(DB[:energy_ledger_entries])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:interval_id, :kind, :key, :label]
    end
  end
end
