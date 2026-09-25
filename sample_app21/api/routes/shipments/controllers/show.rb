# frozen_string_literal: true

module SampleApp21
  class ShipmentsShowController < MK::Controller
    route do |r|
      Catalog.show(r, Shipment, :shipments)
    end
  end
end
