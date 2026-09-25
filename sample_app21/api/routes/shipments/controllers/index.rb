# frozen_string_literal: true

module SampleApp21
  class ShipmentsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, Shipment, :shipments)
    end
  end
end
