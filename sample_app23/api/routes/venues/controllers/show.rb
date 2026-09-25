# frozen_string_literal: true

module SampleApp23
  class VenuesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :venues)
    end
  end
end
