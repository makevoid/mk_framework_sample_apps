# frozen_string_literal: true

module SampleApp21
  class StockLotsShowController < MK::Controller
    route do |r|
      Catalog.show(r, StockLot, :stock_lots)
    end
  end
end
