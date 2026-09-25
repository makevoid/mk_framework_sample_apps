# frozen_string_literal: true

module SampleApp22
  class ClaimsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :claims)
    end
  end
end
