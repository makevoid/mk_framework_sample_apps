# frozen_string_literal: true

module SampleApp21
  class SuppliersShowController < MK::Controller
    route do |r|
      Catalog.show(r, Supplier, :suppliers)
    end
  end
end
