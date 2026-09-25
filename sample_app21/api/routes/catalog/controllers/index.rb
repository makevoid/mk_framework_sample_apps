# frozen_string_literal: true

module SampleApp21
  class CatalogIndexController < MK::Controller
    route do |r|
      Catalog.options
    end
  end
end
