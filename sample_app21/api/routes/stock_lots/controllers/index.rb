# frozen_string_literal: true

module SampleApp21
  class StockLotsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, StockLot, :stock_lots)
    end
  end
end
