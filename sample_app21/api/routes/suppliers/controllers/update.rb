# frozen_string_literal: true

module SampleApp21
  class SuppliersUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, Supplier, :suppliers)
    end
  end
end
