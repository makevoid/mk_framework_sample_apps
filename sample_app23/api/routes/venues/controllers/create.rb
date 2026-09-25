# frozen_string_literal: true

module SampleApp23
  class VenuesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :venues)
    end
  end
end
