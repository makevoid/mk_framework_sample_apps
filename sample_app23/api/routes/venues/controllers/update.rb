# frozen_string_literal: true

module SampleApp23
  class VenuesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :venues)
    end
  end
end
