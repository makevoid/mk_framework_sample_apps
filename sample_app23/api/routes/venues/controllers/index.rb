# frozen_string_literal: true

module SampleApp23
  class VenuesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :venues)
    end
  end
end
