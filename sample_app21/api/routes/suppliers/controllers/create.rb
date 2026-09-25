# frozen_string_literal: true

module SampleApp21
  class SuppliersCreateController < MK::Controller
    route do |r|
      Catalog.create(r, Supplier, :suppliers)
    end
  end
end
