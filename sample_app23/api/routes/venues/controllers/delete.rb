# frozen_string_literal: true

module SampleApp23
  class VenuesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :venues)
    end
  end
end
