# frozen_string_literal: true

module SampleApp21
  class SuppliersDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, Supplier, :suppliers)
    end
  end
end
