# frozen_string_literal: true

module SampleApp33
  class EnergyLedgerEntriesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :energy_ledger_entries)
    end
  end
end
