# frozen_string_literal: true

module SampleApp21
  class SuppliersIndexController < MK::Controller
    route do |r|
      Catalog.index(r, Supplier, :suppliers)
    end
  end
end
