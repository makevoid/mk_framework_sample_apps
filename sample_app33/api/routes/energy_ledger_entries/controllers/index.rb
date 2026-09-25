# frozen_string_literal: true

module SampleApp33
  class EnergyLedgerEntriesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :energy_ledger_entries)
    end
  end
end
